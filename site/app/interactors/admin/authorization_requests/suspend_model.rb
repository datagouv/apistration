class Admin::AuthorizationRequests::SuspendModel < ApplicationInteractor
  def call
    authorization_request.lock!
    context.fail!(message: 'Cette habilitation est déjà suspendue') if authorization_request.suspended?

    authorization_request.update!(suspended_at: Time.zone.now)
  end

  private

  def authorization_request = context.authorization_request
end
