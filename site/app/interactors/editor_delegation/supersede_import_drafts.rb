class EditorDelegation::SupersedeImportDrafts < ApplicationInteractor
  def call
    return if delegation.nil? || delegation.authorization_request.external_id.blank?

    superseded_requests.find_each { |request| supersede(request) }
  end

  private

  def delegation
    context.delegation
  end

  def superseded_requests
    EditorDelegationRequest
      .joins(:editor_delegation_campaign, :authorization_request)
      .where(superseded_at: nil, submitted_at: nil, siret: delegation.authorization_request.siret)
      .where(editor_delegation_campaigns: { editor_id: delegation.editor_id, api: delegation.authorization_request.api })
      .where(authorization_requests: { status: 'draft', external_id: nil })
  end

  def supersede(request)
    revoked_at = Time.zone.now
    delegations = request.authorization_request.editor_delegations.active.where(editor_id: delegation.editor_id).to_a

    EditorDelegationRequest.transaction do
      delegations.each { |imported_delegation| imported_delegation.update!(revoked_at:) }
      request.superseded_at = revoked_at
      request.save!(validate: false)
    end

    context.revoked_delegations += delegations
  end
end
