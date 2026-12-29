class Admin::ProviderIncidentNotifications::CaptureAttributes < ApplicationInteractor
  def call
    context.admin_after_attributes = context.notification.slice('provider_uid', 'subject', 'recipient_emails')
  end
end
