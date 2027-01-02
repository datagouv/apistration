class Admin::UserRequests::Accept < ApplicationOrganizer
  before do
    context.admin_activity_name = 'user_request_accepted'
    context.admin_entity_key = :target
    context.target = context.user_request.target
    context.review_attributes = { status: 'accepted' }
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::UserRequests::LockPending,
    Admin::UserRequests::EnsureAcceptable,
    Admin::UserRequests::ReviewModel,
    Admin::UserRequests::ApplyChange,
    Admin::TrackActivity
end
