class Admin::AuthorizationRequests::UpdateFollowUpModel < ApplicationInteractor
  def call
    authorization_request.assign_attributes(context.follow_up_params)

    context.fail! unless authorization_request.save(context: :follow_up)
  end

  private

  def authorization_request = context.authorization_request
end
