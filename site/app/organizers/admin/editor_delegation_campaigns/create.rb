class Admin::EditorDelegationCampaigns::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_campaign_created'
    context.admin_entity_key = :editor_delegation_campaign
  end

  organize Admin::EditorDelegationCampaigns::CreateModel,
    Admin::TrackActivity
end
