class AddSignatoryContactMetierToEditorDelegationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :editor_delegation_requests, :signatory_contact_metier, :jsonb, default: {}, null: false
  end
end
