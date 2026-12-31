class Admin::ReauthenticationsController < AdminController
  skip_before_action :require_recent_authentication

  def show
    return_to = local_path(params[:return_to]) || admin_users_path
    warn_action_not_saved if params[:unsaved]
    return redirect_to(return_to) if admin_access_open?

    flash.discard(:info)

    @oauth_url = public_send(:"login_proconnect_#{namespace}_path", reauthenticate: true, return_to:)
  end

  private

  def warn_action_not_saved
    info_message(
      title: t('concerns.admin_reauthentication.action_not_saved.title'),
      description: t('concerns.admin_reauthentication.action_not_saved.description')
    )
  end
end
