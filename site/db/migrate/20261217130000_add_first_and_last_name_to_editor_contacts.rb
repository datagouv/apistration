class AddFirstAndLastNameToEditorContacts < ActiveRecord::Migration[8.1]
  def change
    add_column :editor_contacts, :first_name, :string
    add_column :editor_contacts, :last_name, :string
  end
end
