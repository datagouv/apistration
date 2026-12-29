class Admin::ProviderIncidentNotifications::Create < ApplicationOrganizer
  before do
    context.admin_activity_name = 'provider_incident_notified'
    context.admin_entity_key = :notification
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::ProviderIncidentNotifications::SaveModel,
    Admin::ProviderIncidentNotifications::SendEmail,
    Admin::ProviderIncidentNotifications::CaptureAttributes,
    Admin::TrackActivity
end
