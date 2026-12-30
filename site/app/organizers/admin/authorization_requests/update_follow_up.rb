class Admin::AuthorizationRequests::UpdateFollowUp < ApplicationOrganizer
  TRACKED_ATTRIBUTES = %w[needs_follow_up follow_up_note].freeze

  before do
    context.admin_activity_name = 'authorization_request_follow_up_updated'
    context.admin_entity_key = :authorization_request
    context.admin_before_attributes = context.authorization_request.attributes.slice(*TRACKED_ATTRIBUTES)
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::UpdateFollowUpModel,
    Admin::TrackActivity
end
