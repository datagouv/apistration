module AdminReauthentication
  extend ActiveSupport::Concern

  ADMIN_INACTIVITY_TIMEOUT = 1.hour
  ADMIN_ABSOLUTE_TIMEOUT = 4.hours
  RETURN_LOCATION_MAX_BYTES = 1_000

  private

  def require_recent_authentication
    return session[:admin_last_seen_at] = Time.current.to_i if admin_access_open?

    ask_for_recent_authentication
  end

  def require_recent_authentication_to_impersonate
    return if true_user == current_user || admin_authentication_recent?
    return ask_for_recent_authentication if true_user.admin?

    stop_impersonating_user
    redirect_to_root
  end

  def ask_for_recent_authentication
    warn_action_not_saved unless reading_request?

    redirect_to admin_reauthentication_path(return_to: admin_return_location)
  end

  def admin_access_open?
    return true if admin_reauthentication_bypassed?

    admin_authentication_recent? && within?(session[:admin_last_seen_at], ADMIN_INACTIVITY_TIMEOUT)
  end

  def admin_authentication_recent?
    admin_reauthentication_bypassed? || within?(session[:admin_authenticated_at], ADMIN_ABSOLUTE_TIMEOUT)
  end

  def admin_reauthentication_bypassed?
    session[:admin_reauthentication_bypassed] && SessionsManagement::BYPASS_LOGIN_ENVIRONMENTS.include?(Rails.env.to_s)
  end

  def within?(timestamp, duration)
    timestamp.present? && Time.current.to_i - timestamp < duration.to_i
  end

  def admin_return_location
    location = reading_request? && !turbo_frame_request? ? request.fullpath : previous_page
    return admin_users_path if location.nil?

    location.bytesize > RETURN_LOCATION_MAX_BYTES ? location.split('?').first : location
  end

  def previous_page
    url = url_from(request.referer)
    URI(url).request_uri if url
  end

  def reading_request?
    request.get? || request.head?
  end

  def warn_action_not_saved
    info_message(
      title: t('concerns.admin_reauthentication.action_not_saved.title'),
      description: t('concerns.admin_reauthentication.action_not_saved.description')
    )
  end
end
