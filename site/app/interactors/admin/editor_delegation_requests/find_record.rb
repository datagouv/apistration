class Admin::EditorDelegationRequests::FindRecord < ApplicationInteractor
  def call
    context.campaign = campaign
    context.record = request
    context.admin_before_attributes = { 'campaign_name' => campaign.name, 'siret' => request.siret, 'status' => request.status }
  rescue ActiveRecord::RecordNotFound
    context.fail!(message: 'Élément introuvable')
  end

  private

  def campaign
    @campaign ||= context.editor.delegation_campaigns.find(context.campaign_id)
  end

  def request
    @request ||= campaign.editor_delegation_requests.find(context.record_id)
  end
end
