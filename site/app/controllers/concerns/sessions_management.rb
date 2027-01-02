module SessionsManagement
  extend ActiveSupport::Concern

  include AdminReauthenticationCallback

  BYPASS_LOGIN_ENVIRONMENTS = %w[development staging].freeze

  included do
    skip_before_action :require_recent_authentication_to_impersonate
  end

  def new
    redirect_current_user_to_homepage if user_signed_in?
  end

  def create_from_oauth
    sign_in = User::ProconnectSignIn.call(
      provider: params[:provider],
      omniauth_auth: request.env['omniauth.auth'],
      ip: request.remote_ip
    )

    if sign_in.success?
      restore_reauthentication_return_to
      sign_in_and_redirect(sign_in.user)
      open_admin_access(sign_in.auth_time)
    else
      reject_oauth_sign_in(sign_in)
    end
  end

  def failure
    if failure_message == 'proconnect_refused'
      proconnect_level_error_message
    else
      error_message(title: t(".#{failure_message}", default: t('.unknown')))
    end

    redirect_to refused_sign_in_path
  end

  def destroy
    return redirect_to login_path unless user_signed_in?

    User::CloseSession.call(user: current_user, reason: 'logout')
    logout_user

    redirect_to after_logout_path,
      allow_other_host: true
  end

  def after_logout
    success_message(title: t('.success'))

    redirect_to root_path
  end

  def dev_login
    unless BYPASS_LOGIN_ENVIRONMENTS.include?(Rails.env.to_s)
      redirect_to root_path
      return
    end

    sign_in = User::DevSignIn.call(email: params[:email])

    if sign_in.success?
      sign_in_and_redirect(sign_in.user)
      bypass_admin_reauthentication
    else
      error_message(title: 'Compte introuvable')
      redirect_to root_path
    end
  end

  private

  def after_logout_path
    "/auth/proconnect_#{namespace}/logout"
  end

  def reject_oauth_sign_in(sign_in)
    case sign_in.message
    when 'invalid_provider', 'missing_omniauth_data', 'invalid_identity'
      redirect_to login_path
    when 'mfa_missing'
      proconnect_level_error_message
      redirect_to refused_sign_in_path
    when 'stale_authentication'
      stale_authentication_error_message
      redirect_to refused_sign_in_path
    else
      reject_proconnect_login(sign_in)
    end
  end

  def proconnect_level_error_message
    error_message(
      title: t('concerns.sessions_management.proconnect_level_required.title'),
      description: t('concerns.sessions_management.proconnect_level_required.description', support_email: t("#{namespace}.support_email"))
    )
  end

  def reject_proconnect_login(sign_in)
    send(
      extract_flash_kind(sign_in.message),
      title: t(".#{sign_in.message}.title"),
      description: t(".#{sign_in.message}.description", email: sign_in.user_params['email'])
    )

    redirect_to login_path
  end

  def failure_message
    params[:message]
  end

  def extract_flash_kind(message)
    case message
    when 'not_found'
      'info_message'
    else
      'error_message'
    end
  end
end
