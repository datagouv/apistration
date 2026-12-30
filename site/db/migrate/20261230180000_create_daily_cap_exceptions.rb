class CreateDailyCapExceptions < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_cap_exceptions, id: :uuid do |t|
      t.references :authorization_request, type: :uuid, null: false, foreign_key: true
      t.string :scope, null: false
      t.integer :daily_limit, null: false
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.string :reason, null: false
      t.text :comment

      t.timestamps
    end
  end
end
