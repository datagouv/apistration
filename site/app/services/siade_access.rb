class SiadeAccess
  FRENCH_COUNTRY_CODES = Rails.application.config_for(:french_country_codes).freeze

  AllowedIp = Data.define(:range, :editor, :token) do
    def self.list(entries, editor: nil, token: nil)
      entries.map { |entry| new(range: AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(entry)), editor:, token:) }
    end

    def cover?(other)
      [self, other].all?(&:range) && as_ipv6.include?(other.as_ipv6)
    end

    def as_ipv6
      range.ipv4? ? range.ipv4_mapped : range
    end
  end

  Caller = Data.define(:token, :editor, :admin_ips) do
    def ip_filtered?
      ip_lists.any?
    end

    def country_checked?
      admin_ips.all?(&:empty?)
    end

    def accepted_ips
      ip_lists.reduce { |accepted, list| accepted.product(list).filter_map { |ip, other| narrower(ip, other) } }.to_a.select(&:range)
    end

    private

    def ip_lists
      [*admin_ips, AllowedIp.list(token.allowed_ips, editor:, token:)].reject(&:empty?)
    end

    def narrower(allowed_ip, other)
      return allowed_ip if other.cover?(allowed_ip)

      other if allowed_ip.cover?(other)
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
    @own_callers ||= tokens.map { |token| Caller.new(token:, editor: nil, admin_ips: [habilitation_ips.presence || ips_of(delegated_editors)]) }
  end

  def refuses_calls_from_abroad?
    !authorization_request.security_settings&.allow_foreign_ips && callers.any?(&:country_checked?)
  end

  private

  attr_reader :authorization_request, :tokens, :delegated_editors

  def editor_callers
    return [] if authorization_request.closed?

    delegated_editors.flat_map do |editor|
      editor.tokens.select(&:active?).map { |token| Caller.new(token:, editor:, admin_ips: [habilitation_ips, ips_of([editor])]) }
    end
  end

  def habilitation_ips
    @habilitation_ips ||= AllowedIp.list(authorization_request.allowed_ip_ranges)
  end

  def ips_of(editors)
    editors.flat_map { |editor| AllowedIp.list(editor.allowed_ips, editor:) }
  end
end
