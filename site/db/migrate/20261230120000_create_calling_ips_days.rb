class CreateCallingIpsDays < ActiveRecord::Migration[8.1]
  def change
    create_table :calling_ips_days, id: false do |t|
      t.date :day, primary_key: true
      t.datetime :counted_at, null: false
    end
  end
end
