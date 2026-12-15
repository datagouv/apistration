class ValidateEditorDelegationRequestsSubmittedByUserForeignKey < ActiveRecord::Migration[8.1]
  def change
    validate_foreign_key :editor_delegation_requests, :users, column: :submitted_by_user_id
  end
end
