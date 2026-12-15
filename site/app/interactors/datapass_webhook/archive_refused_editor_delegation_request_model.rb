class DatapassWebhook::ArchiveRefusedEditorDelegationRequestModel < ApplicationInteractor
  def call
    return unless refused_editor_delegation_request?

    active_delegations = context.authorization_request.editor_delegations.active.to_a
    context.authorization_request.archive!
    context.revoked_delegations = active_delegations
  end

  private

  def refused_editor_delegation_request?
    %w[refuse refuse_application].include?(context.event) &&
      !context.reopening &&
      context.authorization_request.editor_delegation_request?
  end
end
