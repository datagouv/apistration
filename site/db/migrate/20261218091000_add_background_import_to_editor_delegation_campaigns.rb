class AddBackgroundImportToEditorDelegationCampaigns < ActiveRecord::Migration[8.1]
  def change
    add_column :editor_delegation_campaigns, :import_started_at, :datetime
    add_column :editor_delegation_campaigns, :last_import_report, :jsonb
  end
end
