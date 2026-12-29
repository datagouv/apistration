class Admin::AuthorizationRequests::Reactivate < ApplicationOrganizer
  before do
    context.admin_activity_name = 'authorization_request_reactivated'
    context.admin_entity_key = :authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::EnsureReasonGiven,
    Admin::AuthorizationRequests::ReactivateModel,
    Admin::AuthorizationRequests::BanChosenTokens,
    Admin::AuthorizationRequests::CaptureReactivationAttributes,
    AuthorizationRequest::TrackReactivation,
    Admin::TrackActivity
end
