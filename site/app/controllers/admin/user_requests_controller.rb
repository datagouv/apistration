class Admin::UserRequestsController < AdminController
  def accept
    review(Admin::UserRequests::Accept, t('.success'))
  end

  def refuse
    review(Admin::UserRequests::Refuse, t('.success'), refusal_reason: params[:refusal_reason].to_s)
  end

  private

  def review(organizer, title, **)
    flash_result(organizer.call(user_request:, admin: true_user, namespace:, **), title)

    redirect_to admin_dashboard_path
  end

  def user_request
    UserRequest.for_api(namespace).find(params.expect(:id))
  end
end
