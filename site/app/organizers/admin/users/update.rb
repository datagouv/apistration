class Admin::Users::Update < ApplicationOrganizer
  before do
    context.admin_activity_name = 'user_updated'
    context.admin_entity_key = :user
    context.admin_before_attributes = context.user.slice('editor_id', 'provider_uids')
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::Users::UpdateModel,
    Admin::Users::RegisterProviderMembers,
    User::TrackEditorMembershipChange,
    User::TrackProviderMembershipChange,
    Admin::TrackActivity
end
