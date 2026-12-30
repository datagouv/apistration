class Admin::ProviderMembers::Update < ApplicationOrganizer
  before do
    context.admin_activity_name = 'provider_member_updated'
    context.admin_entity_key = :user
    context.user = context.member.user
    context.admin_before_attributes = context.member.tracked_attributes
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::ProviderMembers::UpdateModel,
    Admin::ProviderMembers::ApplyDashboardAccess,
    Admin::ProviderMembers::CaptureAttributes,
    User::TrackProviderMembershipChange,
    Admin::TrackActivity
end
