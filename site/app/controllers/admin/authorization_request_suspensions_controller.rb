class Admin::AuthorizationRequestSuspensionsController < AdminController
  def create
    result = change_suspension(Admin::AuthorizationRequests::Suspend)
    success_message(title: 'Habilitation suspendue') if result.success?

    redirect_to_security_tab
  end

  def destroy
    result = change_suspension(Admin::AuthorizationRequests::Reactivate, **reactivation_choices)

    if result.success?
      success_message(title: "Habilitation réactivée. Jetons bannis : #{result.banned_jtis.size}")
    else
      flash[:reactivation_choices] = reactivation_choices
    end

    redirect_to_security_tab
  end

  private

  def change_suspension(organizer, **choices)
    result = organizer.call(authorization_request:, reason: params[:reason].to_s.strip, admin: true_user, namespace:, **choices)
    error_message(title: result.message) if result.failure?

    result
  end

  def reactivation_choices
    {
      token_ids_to_ban: Array(params[:token_ids_to_ban]).compact_blank,
      notify_contacts: params[:notify_contacts] == '1'
    }
  end

  def redirect_to_security_tab
    redirect_to admin_authorization_request_path(authorization_request, onglet: 'securite')
  end

  def authorization_request
    @authorization_request ||= AuthorizationRequest.for_api(namespace).find(params.expect(:authorization_request_id))
  end
end
