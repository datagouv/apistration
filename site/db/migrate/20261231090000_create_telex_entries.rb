class CreateTelexEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :telex_entries, id: :uuid do |t|
      t.string :event_name, null: false
      t.string :author_role, null: false
      t.string :author_email, null: false
      t.string :impersonated_email
      t.string :namespace
      t.jsonb :target, default: {}, null: false
      t.jsonb :details, default: {}, null: false

      t.datetime :created_at, null: false
    end

    add_index :telex_entries, :created_at
  end
end
