class CreateVersionMigrationNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :version_migration_notifications, id: :uuid do |t|
      t.references :campaign, type: :uuid, null: false, index: false, foreign_key: { to_table: :version_migration_campaigns }
      t.references :authorization_request, type: :uuid, foreign_key: { on_delete: :nullify }
      t.references :editor, type: :uuid, foreign_key: true
      t.string :email, null: false
      t.string :reference, null: false
      t.string :siret
      t.string :organization_name, null: false
      t.jsonb :calls, null: false, default: {}

      t.timestamps
    end

    add_index :version_migration_notifications, %i[campaign_id authorization_request_id email], unique: true, name: 'idx_version_migration_notifications_once'
  end
end
