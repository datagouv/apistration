class Admin::VersionMigrationCampaigns::SaveModels < ApplicationInteractor
  def call
    context.campaign.save!

    VersionMigrationNotification.insert_all!(rows) # rubocop:disable Rails/SkipsModelValidations
  end

  private

  def rows
    context.selection.notifications.map do |notification|
      notification.slice(:authorization_request_id, :editor_id, :email, :calls).merge(campaign_id: context.campaign.id)
    end
  end
end
