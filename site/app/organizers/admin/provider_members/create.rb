class Admin::ProviderMembers::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'provider_member_added'
    context.admin_entity_key = :user
    context.dashboard_access = context.dashboard_access.presence
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::ProviderMembers::FindOrCreateUser,
    Admin::ProviderMembers::CreateModel,
    Admin::ProviderMembers::ApplyDashboardAccess,
    Admin::ProviderMembers::CaptureAttributes,
    User::TrackProviderMembershipChange,
    Admin::TrackActivity
end
