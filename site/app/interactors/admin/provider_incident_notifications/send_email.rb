class Admin::ProviderIncidentNotifications::SendEmail < ApplicationInteractor
  def call
    mailer.with(notification: context.notification).notify.deliver_later || raise(ActiveJob::EnqueueError, "Email d'incident non mis en file pour #{context.notification.provider_uid}")
  end

  private

  def mailer
    "API#{context.namespace.classify}::ProviderIncidentMailer".constantize
  end
end
