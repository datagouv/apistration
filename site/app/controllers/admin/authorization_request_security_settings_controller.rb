class Admin::AuthorizationRequestSecuritySettingsController < AdminController
  def update
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
    result = Admin::AuthorizationRequests::UpdateSecuritySettings.call(authorization_request: @authorization_request, security_settings_params:, admin: true_user, namespace:)

    if result.success?
      success_message(title: 'Réglages de sécurité mis à jour')
      redirect_to admin_authorization_request_path(@authorization_request, onglet: 'securite')
    else
      render_failure(result)
    end
  end

  private

  def render_failure(result)
    @section = AdminAuthorizationRequestSection.find('securite')
    @security_settings = result.security_settings
    error_message(title: 'Erreur lors de la mise à jour des réglages de sécurité')
    flash.discard(:error)
    render 'admin/authorization_requests/show', status: :unprocessable_content
  end

  def security_settings_params
    params.expect(security_settings: %i[allowed_ips rate_limit_per_minute accept_same_siren_recipients allow_foreign_ips])
  end
end
