class JwtUser
  attr_reader :id, :jti, :scopes, :iat, :siret, :exp, :mcp,
    :rate_limit_per_minute, :allowed_ips, :token_allowed_ips, :editor_token_allowed_ips, :editor_allowed_ips, :editor_id,
    :editor_name, :editor_siret,
    :authorization_request_id, :datapass_id, :throttle_overrides, :allow_foreign_ips

  def self.debugger_id
    '00000000-0000-0000-0000-000000000000'
  end

  def self.france_connect_id
    '11111111-1111-1111-1111-111111111111'
  end

  def initialize(uid:, scopes:, jti:, iat:, exp: nil, blacklisted_at: nil, siret: nil, mcp: false,
                 rate_limit_per_minute: nil, allowed_ips: nil, token_allowed_ips: nil, editor_token_allowed_ips: nil, editor_allowed_ips: nil,
                 editor_id: nil, editor_name: nil, editor_siret: nil,
                 authorization_request_id: nil, authorization_request_suspended: false, datapass_id: nil, throttle_overrides: nil,
                 allow_foreign_ips: nil)
    @id = uid
    @scopes = scopes
    @jti = jti
    @iat = Time.zone.at iat
    @exp = exp
    @blacklisted_at = blacklisted_at
    @siret = siret
    @mcp = mcp
    @rate_limit_per_minute = rate_limit_per_minute
    @throttle_overrides = throttle_overrides || {}
    assign_editor(editor_id:, editor_name:, editor_siret:)
    @authorization_request_id = authorization_request_id
    @authorization_request_suspended = authorization_request_suspended
    @datapass_id = datapass_id
    assign_ip_restrictions(allow_foreign_ips:, allowed_ips:, token_allowed_ips:, editor_token_allowed_ips:, editor_allowed_ips:)
  end

  def editor?
    @editor_id.present?
  end

  def back_office?
    BackOfficeAuthorizationRequests.include?(datapass_id)
  end

  def token_type
    return 'editor_token' if editor?
    return 'france_connect' if id == self.class.france_connect_id

    nil
  end

  def with_delegation(authorization_request_id:, scopes:, allowed_ips:, rate_limit_per_minute:, throttle_overrides: nil, authorization_request_suspended: false, allow_foreign_ips: nil)
    self.class.new(
      **token_attributes,
      authorization_request_id:,
      authorization_request_suspended:,
      scopes:,
      allowed_ips:,
      rate_limit_per_minute:,
      throttle_overrides:,
      allow_foreign_ips:
    )
  end

  def delegated_to(authorization_request)
    security_settings = authorization_request.security_settings

    with_delegation(
      authorization_request_id: authorization_request.id,
      authorization_request_suspended: authorization_request.suspended?,
      scopes: authorization_request.scopes,
      allowed_ips: security_settings&.allowed_ips,
      rate_limit_per_minute: security_settings&.rate_limit_per_minute,
      throttle_overrides: security_settings&.throttle_overrides,
      allow_foreign_ips: authorization_request.allow_foreign_ips
    )
  end

  def ip_restricted?
    ip_allowlists.any?(&:present?)
  end

  def ip_allowed?(request_ip)
    ip_allowlists.all? { |allowlist| IpWhitelist.allowed?(allowlist, request_ip) }
  end

  def refuses_foreign_ips?
    allow_foreign_ips == false && admin_ip_allowlists.all?(&:blank?)
  end

  def has_custom_rate_limit?
    rate_limit_per_minute.present?
  end

  def throttle_override_for(throttle_name)
    override = throttle_overrides[throttle_name]
    return if override.nil?

    Hash.try_convert(override) || { 'limit' => override }
  end

  def has_access?(scope)
    @scopes.include?(scope)
  end

  def logstash_id
    @id
  end

  def token_id
    @jti
  end

  def blacklisted?
    @blacklisted_at.present? && @blacklisted_at < Time.zone.now
  end

  def authorization_request_suspended?
    @authorization_request_suspended.present?
  end

  def mcp?
    @mcp
  end

  def not_expired!
    raise ::JWT::ExpiredSignature if expired?

    self
  end

  def valid?
    jti =~ uuid_regex &&
      id =~ uuid_regex
  end

  def invalid?
    !valid?
  end

  def scope?(scope_name)
    @scopes.include?(scope_name.to_s)
  end

  def one_of_scopes?(scopes)
    scopes.any? { |scope| scope?(scope) }
  end

  def expired?
    @exp.nil? || ::Time.zone.at(@exp).past?
  end

  private

  def token_attributes
    {
      uid: id,
      jti:,
      iat: iat.to_i,
      exp:,
      blacklisted_at: @blacklisted_at,
      siret:,
      mcp: mcp?,
      token_allowed_ips:,
      editor_id:,
      editor_name:,
      editor_siret:,
      editor_token_allowed_ips:,
      editor_allowed_ips:
    }
  end

  def assign_editor(editor_id:, editor_name:, editor_siret:)
    @editor_id = editor_id
    @editor_name = editor_name
    @editor_siret = editor_siret
  end

  def assign_ip_restrictions(allow_foreign_ips:, allowed_ips:, token_allowed_ips:, editor_token_allowed_ips:, editor_allowed_ips:)
    @allow_foreign_ips = allow_foreign_ips
    @allowed_ips = allowed_ips
    @token_allowed_ips = token_allowed_ips
    @editor_token_allowed_ips = editor_token_allowed_ips
    @editor_allowed_ips = editor_allowed_ips
  end

  def ip_allowlists
    [allowed_ips, token_allowed_ips, editor_token_allowed_ips, editor_allowed_ips]
  end

  def admin_ip_allowlists
    [allowed_ips, editor_allowed_ips]
  end

  def uuid_regex
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
  end
end
