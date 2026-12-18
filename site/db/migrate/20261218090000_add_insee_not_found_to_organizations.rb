class AddINSEENotFoundToOrganizations < ActiveRecord::Migration[8.1]
  def change
    add_column :organizations, :insee_not_found, :boolean, default: false, null: false
  end
end
