class ForeignIpsAllowance
  def initialize(admin:)
    @admin = admin
  end

  def allow(datapass_id)
    authorization_request = AuthorizationRequest.find_by(external_id: datapass_id)

    return :not_found if authorization_request.nil?
    return :already_allowed if authorization_request.security_settings&.allow_foreign_ips

    update_settings(authorization_request).success? ? :allowed : :refused
  end

  private

  def update_settings(authorization_request)
    SecurityEvent.assign_namespace(authorization_request.api)

    Admin::AuthorizationRequests::UpdateSecuritySettings.call(
      authorization_request:,
      security_settings_params: params_allowing_foreign_ips(authorization_request.security_settings),
      admin: @admin,
      namespace: authorization_request.api
    )
  end

  def params_allowing_foreign_ips(settings)
    {
      allowed_ips: Array(settings&.allowed_ips).join(' '),
      rate_limit_per_minute: settings&.rate_limit_per_minute,
      accept_same_siren_recipients: settings&.accept_same_siren_recipients ? '1' : '0',
      allow_foreign_ips: '1'
    }
  end
end
