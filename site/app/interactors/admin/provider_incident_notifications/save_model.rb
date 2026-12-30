class Admin::ProviderIncidentNotifications::SaveModel < ApplicationInteractor
  def call
    context.fail! unless context.notification.save
  end
end
