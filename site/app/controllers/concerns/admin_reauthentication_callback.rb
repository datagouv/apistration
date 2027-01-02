module AdminReauthenticationCallback
  extend ActiveSupport::Concern

  private

  def open_admin_access(authenticated_at)
    session[:admin_authenticated_at] = session[:admin_last_seen_at] = [authenticated_at, Time.current.to_i].min if authenticated_at
  end

  def bypass_admin_reauthentication
    session[:admin_reauthentication_bypassed] = true
  end

  def restore_reauthentication_return_to
    session[:return_to] = reauthentication_return_to if reauthentication_return_to
    cookies.delete(:admin_return_to)
  end

  def refused_sign_in_path
    return login_path unless user_signed_in? && reauthentication_requested?

    admin_reauthentication_path(return_to: reauthentication_return_to)
  end

  def reauthentication_return_to
    cookies.encrypted[:admin_return_to] if reauthentication_requested?
  end

  def reauthentication_requested?
    session['omniauth.pc.reauthentication_requested_at'].present?
  end

  def stale_authentication_error_message
    error_message(
      title: t('concerns.admin_reauthentication.stale_authentication.title'),
      description: t('concerns.admin_reauthentication.stale_authentication.description')
    )
  end
end
