class EditorDelegationImport::PrefillDataProtectionOfficers < ApplicationInteractor
  def call
    PrefillDataProtectionOfficersJob.perform_later(context.editor_delegation_campaign)
  end
end
