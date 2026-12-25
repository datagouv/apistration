class AddSubmissionToEditorDelegationRequests < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_reference :editor_delegation_requests, :submitted_by_user, type: :uuid, index: { algorithm: :concurrently }
    add_foreign_key :editor_delegation_requests, :users, column: :submitted_by_user_id, validate: false
    add_column :editor_delegation_requests, :datapass_error, :text
  end
end
