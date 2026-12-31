class UserRequest::AllowedIpsChange::AuthorizationRequestTarget
  def initialize(authorization_request)
    @authorization_request = authorization_request
  end

  def current_ips = @authorization_request.allowed_ip_ranges

  def tolerated_ips = current_ips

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
