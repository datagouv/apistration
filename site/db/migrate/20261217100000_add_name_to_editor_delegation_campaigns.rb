class AddNameToEditorDelegationCampaigns < ActiveRecord::Migration[8.1]
  def up
    add_column :editor_delegation_campaigns, :name, :string
    safety_assured do
      execute 'UPDATE editor_delegation_campaigns SET name = datapass_form_uid'
      change_column_null :editor_delegation_campaigns, :name, false
      add_index :editor_delegation_campaigns, %i[editor_id name], unique: true
    end
  end

  def down
    remove_column :editor_delegation_campaigns, :name
  end
end
