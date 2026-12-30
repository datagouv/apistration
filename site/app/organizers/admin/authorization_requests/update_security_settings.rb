class Admin::AuthorizationRequests::UpdateSecuritySettings < ApplicationOrganizer
  TRACKED_ATTRIBUTES = %w[allowed_ips rate_limit_per_minute accept_same_siren_recipients allow_foreign_ips].freeze

  before do
    context.admin_activity_name = 'authorization_request_security_settings_updated'
    context.admin_entity_key = :authorization_request
    context.security_settings = context.authorization_request.security_settings ||
                                AuthorizationRequestSecuritySettings.new(authorization_request: context.authorization_request)
    context.admin_before_attributes = context.security_settings.attributes.slice(*TRACKED_ATTRIBUTES)
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::UpdateSecuritySettingsModel,
    AuthorizationRequest::TrackSecuritySettingsChange,
    Admin::TrackActivity
end
