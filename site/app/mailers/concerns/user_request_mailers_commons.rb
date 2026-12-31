module UserRequestMailersCommons
  extend ActiveSupport::Concern

  included do
    helper :user_requests

    before_action :attach_logos
  end

  def submitted
    @user_request = params[:user_request]
    admin = params[:admin]

    return unless UserRequestSubscription.notifies?(admin, api: namespace)

    mail(to: admin.email, subject: t('mailers.user_request_mailer.submitted.subject', api_name: api_full_name))
  end
end
