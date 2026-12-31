class SiadeAccess
  FRENCH_COUNTRY_CODES = Rails.application.config_for(:french_country_codes).freeze

  AllowedIp = Data.define(:entry, :editor, :token)

  Caller = Data.define(:token, :editor, :ips_set_by_admins) do
    def ip_filtered?
      applied_ips.any?
    end

    def country_checked?
      ips_set_by_admins.empty?
    end

    def applied_ips
      ips_set_by_admins.presence || token.allowed_ips.map { |entry| AllowedIp.new(entry:, editor:, token:) }
    end
  end

  def self.abroad?(country_code)
    country_code.present? && FRENCH_COUNTRY_CODES.exclude?(country_code)
  end

  def self.open_habilitations
    with_own_token = AuthorizationRequest.where(id: Token.active.select(:authorization_request_model_id))
    delegated = AuthorizationRequest.where(id: EditorDelegation.active.select(:authorization_request_id))

    AuthorizationRequest.where(suspended_at: nil).and(with_own_token.or(delegated))
  end

  def initialize(authorization_request, tokens:, delegated_editors:)
    @authorization_request = authorization_request
    @tokens = tokens
    @delegated_editors = delegated_editors
  end

  def callers
    @callers ||= authorization_request.suspended? ? [] : own_callers + editor_callers
  end

  def own_callers
    @own_callers ||= tokens.map { |token| Caller.new(token:, editor: nil, ips_set_by_admins: habilitation_ips.presence || ips_of(delegated_editors)) }
  end

  def refuses_calls_from_abroad?
    !authorization_request.security_settings&.allow_foreign_ips && callers.any?(&:country_checked?)
  end

  private

  attr_reader :authorization_request, :tokens, :delegated_editors

  def editor_callers
    return [] if authorization_request.closed?

    delegated_editors.flat_map do |editor|
      editor.tokens.select(&:active?).map { |token| Caller.new(token:, editor:, ips_set_by_admins: habilitation_ips.presence || ips_of([editor])) }
    end
  end

  def habilitation_ips
    @habilitation_ips ||= authorization_request.allowed_ip_ranges.map { |entry| AllowedIp.new(entry:, editor: nil, token: nil) }
  end

  def ips_of(editors)
    editors.flat_map { |editor| editor.allowed_ips.map { |entry| AllowedIp.new(entry:, editor:, token: nil) } }
  end
end
