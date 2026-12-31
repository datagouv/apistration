class UserRequest::SaveModel < ApplicationInteractor
  def call
    user_request.target_lock!
    user_request.capture_before

    context.fail! unless user_request.valid?

    user_request.replace_pending!
    user_request.save!
  end

  private

  def user_request = context.user_request
end
