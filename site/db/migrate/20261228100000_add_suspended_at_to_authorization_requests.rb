class AddSuspendedAtToAuthorizationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :authorization_requests, :suspended_at, :datetime
  end
end
