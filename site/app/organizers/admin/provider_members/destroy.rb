class Admin::ProviderMembers::Destroy < ApplicationOrganizer
  before do
    context.admin_activity_name = 'provider_member_removed'
    context.admin_entity_key = :user
    context.user = context.member.user
    context.dashboard_access = false
    context.admin_before_attributes = context.member.tracked_attributes
    context.admin_after_attributes = {}
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::ProviderMembers::ApplyDashboardAccess,
    Admin::ProviderMembers::DestroyModel,
    User::TrackProviderMembershipChange,
    Admin::TrackActivity
end
