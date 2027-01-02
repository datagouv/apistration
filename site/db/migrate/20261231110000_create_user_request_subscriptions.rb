class CreateUserRequestSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :user_request_subscriptions, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, index: false, foreign_key: true
      t.string :api, null: false

      t.timestamps
    end

    add_index :user_request_subscriptions, %i[user_id api], unique: true
  end
end
