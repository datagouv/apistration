class Admin::EditorDelegationCampaigns::Import < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_campaign_imported'
    context.admin_entity_key = :editor_delegation_campaign
  end

  organize EditorDelegationImport::VerifyEstablishments,
    EditorDelegationImport::Run,
    EditorDelegationImport::PrefillDataProtectionOfficers,
    EditorDelegationImport::CaptureReport,
    Admin::TrackActivity
end
