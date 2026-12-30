class Admin::AuthorizationRequests::IgnoreSecurityPoint < ApplicationOrganizer
  before do
    context.admin_activity_name = 'authorization_request_security_point_ignored'
    context.admin_entity_key = :authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::EnsureReasonGiven,
    Admin::AuthorizationRequests::EnsureFactsReviewed,
    Admin::AuthorizationRequests::IgnoreSecurityPointModel,
    Admin::TrackActivity
end
