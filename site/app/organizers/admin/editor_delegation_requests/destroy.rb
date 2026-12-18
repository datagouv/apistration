class Admin::EditorDelegationRequests::Destroy < ApplicationOrganizer
  include SecurityEvent::StepTracking

  tracks_with EditorDelegation::TrackRevocations

  before do
    context.admin_activity_name = 'editor_delegation_request_deleted'
    context.admin_entity_key = :editor
    context.revoked_delegations = []
    context.delegation_revocation_source = 'request_deleted'
  end

  organize Admin::EditorDelegationRequests::FindRecord,
    Admin::EditorDelegationRequests::DestroyModel,
    Admin::Editors::CaptureRecordAttributes,
    Admin::TrackActivity
end
