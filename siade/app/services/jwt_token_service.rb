class JwtTokenService
  include Singleton

  DINUM_SIRET = '13002526500013'.freeze
  STAGING_TOKEN_SUBJECT = 'staging'.freeze
  STAGING_TOKEN_JTI = '00000000-0000-0000-0000-000000000000'.freeze
  RETENTION = 1.hour
  RELOAD_STATEMENT_TIMEOUT = '500ms'.freeze
  TRANSIENT_DATABASE_ERRORS = [
    ActiveRecord::ConnectionNotEstablished,
    ActiveRecord::ConnectionFailed,
    ActiveRecord::QueryCanceled,
    ActiveRecord::PreparedStatementCacheExpired
  ].freeze

  class ExtractionError < StandardError
    attr_reader :reason

    def initialize(reason)
      @reason = reason
      super(reason.to_s)
    end
  end

  def extract_user(jwt_token)
    cached = cache.read(jwt_token)
    return cached.user if cached&.fresh?

    load_and_cache_user!(jwt_token, reload: cached.present?)
  rescue *TRANSIENT_DATABASE_ERRORS => e
    raise if cached.nil?

    serve_stale_user(cached, e)
  rescue JWT::VerificationError
    raise ExtractionError, invalid_signature_reason(jwt_token)
  rescue JWT::DecodeError
    raise ExtractionError, :malformed
  rescue ActiveRecord::RecordNotFound
    cache.write(jwt_token, nil)
    raise ExtractionError, :not_found
  end

  private

  def cache
    EncryptedCache.instance
  end

  def load_and_cache_user!(jwt_token, reload:)
    decoded_token = decode_token(jwt_token)

    jwt_data = decoded_token.slice(:uid, :roles, :scopes, :jti, :iat, :exp, :mcp)

    jwt_data[:scopes] ||= jwt_data.delete(:roles) if jwt_data[:roles].present?

    jwt_data = enhance_jwt_data(jwt_data, decoded_token, reload:)

    build_and_cache_user!(jwt_token, jwt_data)
  end

  def enhance_jwt_data(jwt_data, decoded_token, reload:)
    return enhanced_jwt_data_with_token_for_internal_token(jwt_data, decoded_token) if internal_token?(decoded_token[:jti])

    return enhanced_jwt_data_from_database(jwt_data, decoded_token) unless reload

    with_reload_statement_timeout { enhanced_jwt_data_from_database(jwt_data, decoded_token) }
  end

  def enhanced_jwt_data_from_database(jwt_data, decoded_token)
    if decoded_token[:editor]
      enhanced_jwt_data_for_editor_token(jwt_data, decoded_token)
    else
      enhanced_jwt_data_with_token_from_database(jwt_data, decoded_token)
    end
  end

  def with_reload_statement_timeout(&)
    ApplicationRecord.within_statement_timeout(RELOAD_STATEMENT_TIMEOUT, &)
  end

  def enhanced_jwt_data_for_editor_token(jwt_data, decoded_token)
    editor_token = EditorToken.find(decoded_token[:jti])

    jwt_data.merge(editor_token.to_jwt_user_attributes.except(:uid, :jti, :iat))
  end

  def enhanced_jwt_data_with_token_for_internal_token(jwt_data, decoded_token)
    jwt_data[:scopes] = decoded_token[:scopes]
    jwt_data[:siret] = DINUM_SIRET

    jwt_data
  end

  def enhanced_jwt_data_with_token_from_database(jwt_data, decoded_token)
    token = extract_token_from_database!(decoded_token)

    jwt_data[:siret] = token.siret
    jwt_data[:scopes] = token.scopes
    jwt_data[:blacklisted_at] = token.blacklisted_at
    jwt_data[:exp] = token.exp
    jwt_data[:mcp] = jwt_data[:mcp] || token.mcp

    enrich_with_authorization_request(jwt_data, token)
    enrich_with_security_settings(jwt_data, token)

    jwt_data
  end

  def enrich_with_authorization_request(jwt_data, token)
    jwt_data[:authorization_request_id] = token.authorization_request_model_id
    jwt_data[:authorization_request_suspended] = token.authorization_request&.suspended?
    jwt_data[:datapass_id] = token.authorization_request&.external_id
    jwt_data[:allow_foreign_ips] = token.authorization_request&.allow_foreign_ips
  end

  def enrich_with_security_settings(jwt_data, token)
    jwt_data[:token_allowed_ips] = token.allowed_ips_as_strings
    jwt_data[:editor_allowed_ips] = token.authorization_request&.editor_ips_for_own_tokens

    security_settings = token.authorization_request&.security_settings
    return unless security_settings

    jwt_data[:rate_limit_per_minute] = security_settings.rate_limit_per_minute
    jwt_data[:allowed_ips] = security_settings.allowed_ips
    jwt_data[:throttle_overrides] = security_settings.throttle_overrides
  end

  def build_and_cache_user!(jwt_token, jwt_data)
    user = JwtUser.new(**jwt_data)

    cache.write(jwt_token, CachedJwtUser.new(user), expires_in: RETENTION)

    user
  end

  def serve_stale_user(cached, error)
    track_stale_user(cached.user, error)

    cached.user
  end

  def track_stale_user(user, error)
    MonitoringService.instance.track_with_added_context(
      :warn,
      'JwtUser served stale: database reload failed',
      {
        token_id: user.jti,
        error_class: error.class.name,
        error_message: error.message
      },
      fingerprint: ['jwt_user_served_stale']
    )
  end

  def internal_token?(jti)
    [
      JwtUser.debugger_id
    ].include?(jti)
  end

  def extract_token_from_database!(decoded_token)
    Token.find(decoded_token[:jti])
  end

  def decode_token(jwt_token)
    decoded_tokens = JWT.decode(jwt_token, hash_secret, true, { verify_expiration: false, algorithm: hash_algo })
    decoded_tokens.fetch(0).deep_symbolize_keys
  end

  def invalid_signature_reason(jwt_token)
    payload = unverified_payload(jwt_token)
    return :invalid_signature if payload.nil?

    staging_token = staging_token?(payload)

    if Rails.env.staging? && !staging_token
      :production_token_on_staging
    elsif Rails.env.production? && staging_token
      :staging_token_on_production
    else
      :invalid_signature
    end
  end

  def unverified_payload(jwt_token)
    Hash.try_convert(JWT.decode(jwt_token, nil, false).fetch(0))
  rescue JWT::DecodeError
    nil
  end

  def staging_token?(payload)
    payload['sub'] == STAGING_TOKEN_SUBJECT || payload['jti'] == STAGING_TOKEN_JTI
  end

  def hash_secret
    Siade.credentials[:jwt_hash_secret]
  end

  def hash_algo
    Siade.credentials[:jwt_hash_algo]
  end
end
