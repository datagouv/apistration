class CreateDailyCallCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_call_counts, id: :uuid do |t|
      t.references :authorization_request, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.uuid :token_id
      t.date :day, null: false
      t.string :ip, null: false
      t.integer :calls_count, null: false
      t.string :country_code
    end

    add_index :daily_call_counts, %i[authorization_request_id day ip token_id], unique: true
    add_index :daily_call_counts, :day
  end
end
