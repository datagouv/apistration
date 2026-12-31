class Admin::VersionMigrationCampaigns::SendEmails < ApplicationInteractor
  def call
    context.campaign.notifications.uniq(&:email).each do |notification|
      mailer.with(notification:).notify.deliver_later || raise(ActiveJob::EnqueueError, "Email de migration non mis en file pour la campagne #{context.campaign.id}")
    end
  end

  private

  def mailer
    "API#{context.campaign.api.classify}::VersionMigrationMailer".constantize
  end
end
