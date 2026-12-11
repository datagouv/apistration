class AddAcceptSameSirenRecipientsToAuthorizationRequestSecuritySettings < ActiveRecord::Migration[8.1]
  def change
    add_column :authorization_request_security_settings, :accept_same_siren_recipients, :boolean, null: false, default: false
  end
end
