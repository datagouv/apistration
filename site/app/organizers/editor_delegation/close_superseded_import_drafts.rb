class EditorDelegation::CloseSupersededImportDrafts < ApplicationOrganizer
  include SecurityEvent::StepTracking

  tracks_with EditorDelegation::TrackRevocations

  before do
    context.revoked_delegations = []
    context.delegation_revocation_source = 'import_superseded'
  end

  organize EditorDelegation::SupersedeImportDrafts
end
