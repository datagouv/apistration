class CreateIgnoredSecurityProblems < ActiveRecord::Migration[8.1]
  def change
    create_table :ignored_security_problems, id: :uuid do |t|
      t.references :authorization_request, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :admin, type: :uuid, null: false, foreign_key: { to_table: :users }
      t.string :problem, null: false
      t.text :reason, null: false
      t.string :known_facts, array: true, null: false, default: []
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :ignored_security_problems, %i[authorization_request_id problem], unique: true
  end
end
