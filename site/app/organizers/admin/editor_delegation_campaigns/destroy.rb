class Admin::EditorDelegationCampaigns::Destroy < ApplicationOrganizer
  include SecurityEvent::StepTracking

  tracks_with EditorDelegation::TrackRevocations

  before do
    context.admin_activity_name = 'editor_delegation_campaign_deleted'
    context.admin_entity_key = :editor
    context.association = :delegation_campaigns
    context.revoked_delegations = []
    context.delegation_revocation_source = 'campaign_deleted'
  end

  organize Admin::Editors::FindRecord,
    Admin::EditorDelegationCampaigns::DestroyModel,
    Admin::Editors::CaptureRecordAttributes,
    Admin::TrackActivity
end
