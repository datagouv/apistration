class CreateVersionMigrationCampaigns < ActiveRecord::Migration[8.1]
  def change
    create_table :version_migration_campaigns, id: :uuid do |t|
      t.references :admin, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.string :api, null: false
      t.string :endpoint_uid, null: false
      t.string :endpoint_title, null: false
      t.string :subject, null: false
      t.text :body, null: false

      t.timestamps
    end

    add_index :version_migration_campaigns, %i[api endpoint_uid created_at], name: 'idx_version_migration_campaigns_sheet'
  end
end
