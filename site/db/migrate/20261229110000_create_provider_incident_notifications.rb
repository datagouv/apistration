class CreateProviderIncidentNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :provider_incident_notifications, id: :uuid do |t|
      t.references :admin, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.string :namespace, null: false
      t.string :provider_uid, null: false
      t.string :subject, null: false
      t.text :body, null: false
      t.string :recipient_emails, array: true, null: false, default: []

      t.timestamps
    end

    add_index :provider_incident_notifications, %i[namespace created_at]
  end
end
