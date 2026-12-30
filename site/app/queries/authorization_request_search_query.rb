class AuthorizationRequestSearchQuery
  DISPLAYED_DATAPASS_NUMBER = /\A#(\d+)\z/
  TEXT_CONDITION = <<~SQL.squish.freeze
    authorization_requests.external_id ILIKE :pattern
    OR authorization_requests.siret ILIKE :pattern
    OR authorization_requests.intitule ILIKE :pattern
  SQL

  def initialize(relation, term)
    @relation = relation
    @term = term.to_s.delete("\u0000").strip
  end

  def call
    return @relation if @term.blank?

    @relation.where(id: matches.select(:id))
  end

  private

  def matches
    return allowing_ip if ip
    return matching_text.or(AuthorizationRequest.where(id: ids_by_contact_email)) if @term.include?('@')

    matching_text
  end

  def ip
    return if @term.include?('%')

    @ip ||= parse_ip(@term)
  end

  def parse_ip(entry)
    AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(entry))
  end

  def allowing_ip
    AuthorizationRequest
      .where(id: ids_by_own_allowed_ips)
      .or(AuthorizationRequest.where(id: ids_by_token_allowed_ips))
  end

  def ids_by_own_allowed_ips
    AuthorizationRequestSecuritySettings
      .where("allowed_ips <> '[]'")
      .pluck(:authorization_request_id, :allowed_ips)
      .filter_map { |id, entries| id if allows_ip?(entries) }
  end

  def allows_ip?(entries)
    Array(entries).any? { |entry| parse_ip(entry)&.include?(ip) }
  end

  def ids_by_token_allowed_ips
    Token.active
      .where('CAST(:ip AS inet) <<= ANY(tokens.allowed_ips)', ip: ip.cidr)
      .select(:authorization_request_model_id)
  end

  def matching_text
    AuthorizationRequest.where(TEXT_CONDITION, pattern: pattern(@term.sub(DISPLAYED_DATAPASS_NUMBER, '\\1')))
  end

  def ids_by_contact_email
    UserAuthorizationRequestRole
      .joins(:user)
      .where('users.email ILIKE :pattern', pattern: pattern(@term))
      .select(:authorization_request_id)
  end

  def pattern(value)
    "%#{ActiveRecord::Base.sanitize_sql_like(value)}%"
  end
end
