class UserRequest::AllowedIpsChange::AuthorizationRequestTarget
  def initialize(authorization_request)
    @authorization_request = authorization_request
  end

  def current_ips = @authorization_request.allowed_ip_ranges

  def tolerated_ips
    current_ips.select { |entry| AllowedIpsValidator.parse(entry)&.ipv4? }
  end

  def editors_filtering_instead
    return [] if current_ips.any?

    @authorization_request.editor_delegations.active.includes(:editor).map(&:editor).select { |editor| editor.allowed_ips.any? }
  end

  def country_checked?
    current_ips.empty? && editors_filtering_instead.empty? && !@authorization_request.security_settings&.allow_foreign_ips
  end

  def changeable_by?(user, **)
    AuthorizationRequestPolicy.new(user, @authorization_request).request_allowed_ips_change?
  end

  def lock!
    @authorization_request.lock!
    @authorization_request.security_settings&.lock!
  end

  def update(allowed_ips, admin:, namespace:)
    settings = @authorization_request.security_settings
    result = Admin::AuthorizationRequests::UpdateSecuritySettings.call(
      authorization_request: @authorization_request,
      security_settings_params: Admin::AuthorizationRequests::SecuritySettingsParams.keeping(settings, allowed_ips: allowed_ips.join(' ')),
      admin:,
      namespace:
    )

    result.success? ? [] : result.security_settings.errors.full_messages
  end
end
