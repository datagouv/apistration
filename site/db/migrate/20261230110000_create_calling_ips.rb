class CreateCallingIps < ActiveRecord::Migration[8.1]
  def change
    create_table :calling_ips, id: :uuid do |t|
      t.references :authorization_request, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.date :day, null: false
      t.string :ip, null: false
      t.integer :calls_count, null: false
      t.string :country_code
    end

    add_index :calling_ips, %i[authorization_request_id day ip], unique: true
    add_index :calling_ips, :day
  end
end
