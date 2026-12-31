class Admin::VersionMigrationCampaigns::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'version_migration_notified'
    context.admin_entity_key = :campaign
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::VersionMigrationCampaigns::LockSheet,
    Admin::VersionMigrationCampaigns::CheckRecipients,
    Admin::VersionMigrationCampaigns::SaveModels,
    Admin::VersionMigrationCampaigns::SendEmails,
    Admin::VersionMigrationCampaigns::CaptureAttributes,
    Admin::TrackActivity
end
