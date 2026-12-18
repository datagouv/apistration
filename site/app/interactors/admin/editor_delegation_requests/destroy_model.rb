class Admin::EditorDelegationRequests::DestroyModel < ApplicationInteractor
  def call
    context.revoked_delegations = ActiveRecord::Base.transaction do
      request.lock!
      context.fail!(message: 'La demande de cet établissement a déjà été soumise ou envoyée à DataPass') unless request.deletable?

      request.destroy_with_authorization_request!
    end
  end

  private

  def request
    context.record
  end
end
