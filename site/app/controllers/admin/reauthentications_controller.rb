class Admin::ReauthenticationsController < AdminController
  skip_before_action :require_recent_authentication

  def show
    return_to = local_path(params[:return_to]) || admin_users_path
    return redirect_to(return_to) if admin_access_open?

    @oauth_url = public_send(:"login_proconnect_#{namespace}_path", reauthenticate: true, return_to:)
  end
end
