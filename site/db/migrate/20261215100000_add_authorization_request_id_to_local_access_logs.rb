class AddAuthorizationRequestIdToLocalAccessLogs < ActiveRecord::Migration[8.1]
  def change
    return unless Rails.env.local?

    add_column :access_logs, :authorization_request_id, :uuid
  end
end
