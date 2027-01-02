class UserRequest::NotifyAdmins < ApplicationInteractor
  def call
    UserRequestSubscription.where(api: user_request.api).includes(:user).find_each do |subscription|
      mailer.with(user_request:, admin: subscription.user).submitted.deliver_later
    end
  end

  private

  def user_request = context.user_request

  def mailer
    "api_#{user_request.api}".camelize.constantize::UserRequestMailer
  end
end
