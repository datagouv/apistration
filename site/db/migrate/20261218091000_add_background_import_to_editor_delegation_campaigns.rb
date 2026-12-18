class AddBackgroundImportToEditorDelegationCampaigns < ActiveRecord::Migration[8.1]
  def change
    change_table :editor_delegation_campaigns, bulk: true do |t|
      t.datetime :import_started_at
      t.jsonb :last_import_report
    end
  end
end
