class AddSupersededAtToEditorDelegationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :editor_delegation_requests, :superseded_at, :datetime
  end
end
