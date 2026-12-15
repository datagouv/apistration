class AddDataProtectionOfficerFromCnilToEditorDelegationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :editor_delegation_requests, :data_protection_officer_from_cnil, :boolean, default: false, null: false
  end
end
