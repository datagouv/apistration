class Admin::EditorDelegationCampaigns::AttachDocuments < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_campaign_documents_attached'
    context.admin_entity_key = :editor_delegation_campaign
  end

  organize Admin::EditorDelegationCampaigns::DepositDocuments,
    Admin::TrackActivity
end
