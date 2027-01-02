class Admin::UserRequestSubscriptions::Update < ApplicationOrganizer
  before do
    context.admin_activity_name = 'user_request_subscription_updated'
    context.admin_entity_key = :admin
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::UserRequestSubscriptions::UpdateModel,
    Admin::TrackActivity
end
