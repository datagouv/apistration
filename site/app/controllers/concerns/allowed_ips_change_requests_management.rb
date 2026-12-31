module AllowedIpsChangeRequestsManagement
  extend ActiveSupport::Concern

  included do
    before_action :refuse_impersonated_request
  end

  def new
    @user_request = build_request(suggested_ips.join("\n"))

    render form_template
  end

  def create
    @user_request = build_request(params.expect(user_request: [:allowed_ips_text])[:allowed_ips_text])

    if UserRequest::Submit.call(user_request: @user_request).success?
      success_message(title: t('shared.allowed_ips_change_requests.create.success.title'), description: t('shared.allowed_ips_change_requests.create.success.description'))
      redirect_to return_path
    else
      render form_template, status: :unprocessable_content
    end
  end

  def destroy
    if UserRequest::AllowedIpsChange.where(target: request_target).find(params.expect(:user_request_id)).withdraw
      success_message(title: t('shared.allowed_ips_change_requests.destroy.success.title'))
    else
      error_message(title: t('shared.allowed_ips_change_requests.destroy.error.title'))
    end

    redirect_to return_path
  end

  private

  def suggested_ips
    pending_request = UserRequest::AllowedIpsChange.pending.find_by(target: request_target)

    pending_request.nil? || pending_request.stale? ? build_request(nil).current_ips : pending_request.requested_ips
  end

  def refuse_impersonated_request
    return if true_user == current_user

    error_message(title: t('shared.allowed_ips_change_requests.impersonated'))
    redirect_to return_path
  end

  def build_request(allowed_ips_text)
    UserRequest::AllowedIpsChange.new(target: request_target, requester: current_user, api: request_api, allowed_ips_text:)
  end
end
