class Admin::DailyCapExceptions::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'daily_cap_exception_granted'
    context.admin_entity_key = :authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::DailyCapExceptions::CreateModel,
    Admin::TrackActivity
end
