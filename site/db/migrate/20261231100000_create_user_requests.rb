class CreateUserRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :user_requests, id: :uuid do |t|
      t.string :kind, null: false
      t.string :status, null: false, default: 'pending'
      t.string :api, null: false
      t.references :target, type: :uuid, polymorphic: true, null: false
      t.references :requester, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.jsonb :before, null: false, default: {}
      t.jsonb :after, null: false, default: {}
      t.references :reviewer, type: :uuid, foreign_key: { to_table: :users }
      t.datetime :reviewed_at
      t.text :refusal_reason

      t.timestamps
    end

    add_index :user_requests, %i[kind target_type target_id], unique: true, where: "status = 'pending'", name: 'index_user_requests_on_pending_target'
    add_index :user_requests, %i[api status created_at]
  end
end
