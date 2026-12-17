class EditorDelegation::Revoke < ApplicationInteractor
  def call
    context.delegation = find_delegation
    context.delegation.update!(revoked_at: Time.zone.now)
  rescue ActiveRecord::RecordNotFound
    fail!(I18n.t('concerns.delegations_management.destroy.error.not_found'), :warning, delegation_id: context.delegation_id)
  end

  private

  def find_delegation
    context.authorization_request.editor_delegations.active.find(context.delegation_id)
  end
end
