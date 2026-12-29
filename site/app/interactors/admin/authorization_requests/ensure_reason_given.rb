class Admin::AuthorizationRequests::EnsureReasonGiven < ApplicationInteractor
  def call
    context.fail!(message: 'Le motif est obligatoire') if context.reason.blank?
  end
end
