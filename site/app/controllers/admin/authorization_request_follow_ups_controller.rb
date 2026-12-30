class Admin::AuthorizationRequestFollowUpsController < AdminController
  def update
    @authorization_request = AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
    result = Admin::AuthorizationRequests::UpdateFollowUp.call(authorization_request: @authorization_request, follow_up_params:, admin: true_user, namespace:)

    if result.success?
      success_message(title: "Suivi de l'habilitation mis à jour")
      redirect_to admin_authorization_request_path(@authorization_request, onglet: 'securite')
    else
      render_failure
    end
  end

  private

  def render_failure
    @section = AdminAuthorizationRequestSection.find('securite')
    @security_settings = @authorization_request.security_settings || AuthorizationRequestSecuritySettings.new
    error_message(title: "Erreur lors de la mise à jour du suivi de l'habilitation", description: @authorization_request.errors.map(&:message).to_sentence)
    flash.discard(:error)
    render 'admin/authorization_requests/show', status: :unprocessable_content
  end

  def follow_up_params
    params.expect(follow_up: %i[needs_follow_up follow_up_note])
  end
end
