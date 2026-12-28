class Admin::AuthorizationRequests::ReactivateModel < ApplicationInteractor
  def call
    authorization_request.lock!
    context.fail!(message: "Cette habilitation n'est pas suspendue") unless authorization_request.suspended?

    context.suspended_at = authorization_request.suspended_at
    authorization_request.update!(suspended_at: nil)
  end

  private

  def authorization_request = context.authorization_request
end
