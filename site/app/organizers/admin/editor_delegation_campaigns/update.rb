class Admin::EditorDelegationCampaigns::Update < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_campaign_updated'
    context.admin_entity_key = :record
    context.association = :delegation_campaigns
  end

  organize Admin::Editors::FindRecord,
    Admin::EditorDelegationCampaigns::UpdateModel,
    Admin::Editors::CaptureRecordAttributes,
    Admin::TrackActivity
end
