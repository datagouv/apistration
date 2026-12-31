class Admin::VersionMigrationCampaigns::SendEmails < ApplicationInteractor
  def call
    context.selection.recipients.each do |person|
      mailer.with(campaign: context.campaign, email: person.email).notify.deliver_later || raise(ActiveJob::EnqueueError, "Email de migration non mis en file pour la campagne #{context.campaign.id}")
    end
  end

  private

  def mailer
    "API#{context.campaign.api.classify}::VersionMigrationMailer".constantize
  end
end
