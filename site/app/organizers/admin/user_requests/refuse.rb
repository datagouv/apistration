class Admin::UserRequests::Refuse < ApplicationOrganizer
  before do
    context.admin_activity_name = 'user_request_refused'
    context.admin_entity_key = :target
    context.target = context.user_request.target
    context.review_attributes = { status: 'refused', refusal_reason: context.refusal_reason }
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::UserRequests::LockPending,
    Admin::UserRequests::ReviewModel,
    Admin::TrackActivity
end
