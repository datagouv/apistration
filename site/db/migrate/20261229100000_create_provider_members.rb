class CreateProviderMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :provider_members, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, foreign_key: true, index: false
      t.string :provider_uid, null: false
      t.string :kind, null: false

      t.timestamps
    end

    add_index :provider_members, %i[user_id provider_uid], unique: true
    add_index :provider_members, :provider_uid
  end
end
