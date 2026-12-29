class Admin::AuthorizationRequests::Suspend < ApplicationOrganizer
  before do
    context.admin_activity_name = 'authorization_request_suspended'
    context.admin_entity_key = :authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::EnsureReasonGiven,
    Admin::AuthorizationRequests::SuspendModel,
    Admin::AuthorizationRequests::CaptureSuspensionAttributes,
    AuthorizationRequest::TrackSuspension,
    Admin::TrackActivity
end
