class DatapassWebhook::ScheduleBrevoContactsUpdate < ApplicationInteractor
  def call
    UpdateBrevoContactsJob.perform_later(context.authorization_request.id)
  end
end
