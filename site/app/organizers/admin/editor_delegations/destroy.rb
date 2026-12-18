class Admin::EditorDelegations::Destroy < ApplicationOrganizer
  before do
    context.admin_activity_name = 'editor_delegation_revoked'
    context.admin_entity_key = :authorization_request
    context.delegation_revocation_source = 'admin'
  end

  organize EditorDelegation::Withdraw,
    Admin::EditorDelegations::CaptureDelegationAttributes,
    Admin::TrackActivity
end
