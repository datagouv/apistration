class AddAllowForeignIpsToAuthorizationRequestSecuritySettings < ActiveRecord::Migration[8.1]
  def change
    add_column :authorization_request_security_settings, :allow_foreign_ips, :boolean, null: false, default: false
  end
end
