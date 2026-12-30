class AddFollowUpToAuthorizationRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :authorization_requests, :needs_follow_up, :boolean, null: false, default: false
    add_column :authorization_requests, :follow_up_note, :text
  end
end
