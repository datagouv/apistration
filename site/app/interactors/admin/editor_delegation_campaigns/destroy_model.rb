class Admin::EditorDelegationCampaigns::DestroyModel < ApplicationInteractor
  def call
    check_deletable

    context.admin_before_attributes = context.admin_before_attributes.merge('establishments_count' => requests.size)
    context.revoked_delegations = ActiveRecord::Base.transaction { destroy_campaign }
  end

  private

  def check_deletable
    context.fail!(message: 'Une demande de la campagne a déjà été envoyée à DataPass') unless campaign.deletable?
    context.fail!(message: "Saisissez « #{campaign.datapass_form_uid} » pour confirmer la suppression") unless confirmed?
  end

  def destroy_campaign
    delegations = requests.flat_map { |request| destroy_request(request) }
    campaign.destroy!
    delegations
  end

  def destroy_request(request)
    authorization_request = request.authorization_request
    active_delegations = authorization_request.editor_delegations.reject(&:revoked_at)
    request.destroy!
    authorization_request.reload.destroy!
    active_delegations
  end

  def confirmed?
    context.confirmation.to_s.strip == campaign.datapass_form_uid
  end

  def requests
    @requests ||= campaign.editor_delegation_requests.includes(authorization_request: :editor_delegations).to_a
  end

  def campaign
    context.record
  end
end
