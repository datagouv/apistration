class Admin::DailyCapExceptions::Destroy < ApplicationOrganizer
  before do
    context.admin_activity_name = 'daily_cap_exception_withdrawn'
    context.admin_entity_key = :authorization_request
  end

  organize Admin::DailyCapExceptions::DestroyModel,
    Admin::TrackActivity
end
