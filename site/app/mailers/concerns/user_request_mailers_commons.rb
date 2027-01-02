module UserRequestMailersCommons
  extend ActiveSupport::Concern

  included do
    helper :user_requests
    helper ActionView::RecordIdentifier

    before_action :attach_logos
    before_deliver :ensure_still_relevant
  end

  def submitted
    @user_request = params[:user_request]

    mail(to: params[:admin].email, subject: t('mailers.user_request_mailer.submitted.subject', api_name: api_full_name, target: view_context.user_request_target_name(@user_request).squish))
  end

  private

  def ensure_still_relevant
    throw :abort unless @user_request.pending? && UserRequestSubscription.notifies?(params[:admin], api: namespace)
  end
end
