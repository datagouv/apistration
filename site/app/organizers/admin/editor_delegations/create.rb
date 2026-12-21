class Admin::EditorDelegations::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_granted'
    context.admin_entity_key = :authorization_request
    context.delegation_source = 'admin'
  end

  organize EditorDelegation::Grant,
    Admin::EditorDelegations::CaptureDelegationAttributes,
    Admin::TrackActivity
end
