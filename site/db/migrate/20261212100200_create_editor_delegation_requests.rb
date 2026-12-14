class CreateEditorDelegationRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :editor_delegation_requests, id: :uuid do |t|
      t.references :editor_delegation_campaign, type: :uuid, null: false, foreign_key: true, index: false
      t.string :siret, null: false
      t.string :contact_email, null: false
      t.references :authorization_request, type: :uuid, null: false, foreign_key: true, index: { unique: true }
      t.jsonb :data, null: false, default: {}
      t.datetime :imported_at, null: false
      t.datetime :submitted_at
      t.timestamps
    end

    add_index :editor_delegation_requests, %i[editor_delegation_campaign_id siret], unique: true
    add_index :editor_delegation_requests, :contact_email
  end
end
