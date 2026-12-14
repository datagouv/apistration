class CreateEditorDelegationCampaigns < ActiveRecord::Migration[8.1]
  def change
    create_table :editor_delegation_campaigns, id: :uuid do |t|
      t.references :editor, type: :uuid, null: false, foreign_key: true, index: false
      t.string :api, null: false
      t.string :datapass_form_uid, null: false
      t.string :cadre_juridique_url
      t.boolean :cadre_juridique_document_required, null: false, default: false
      t.boolean :technical_contact_from_editor, null: false, default: false
      t.datetime :last_imported_at
      t.timestamps
    end

    add_index :editor_delegation_campaigns, %i[editor_id datapass_form_uid], unique: true
  end
end
