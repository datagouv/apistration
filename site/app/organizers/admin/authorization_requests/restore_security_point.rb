class Admin::AuthorizationRequests::RestoreSecurityPoint < ApplicationOrganizer
  before do
    context.admin_activity_name = 'authorization_request_security_point_restored'
    context.admin_entity_key = :authorization_request
    context.authorization_request = context.ignored_security_point.authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::RestoreSecurityPointModel,
    Admin::TrackActivity
end
