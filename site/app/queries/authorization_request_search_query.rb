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
    return allowed_ips.authorization_requests if allowed_ips.ip
    return matching_text.or(AuthorizationRequest.where(id: ids_by_contact_email)) if @term.include?('@')

    matching_text
  end

  def allowed_ips
    @allowed_ips ||= AllowedIpsQuery.new(@term)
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
