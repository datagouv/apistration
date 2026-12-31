module VersionMigrationMailersCommons
  extend ActiveSupport::Concern

  included do
    before_action :attach_logos

    helper :version_migration
  end

  def notify
    email = params[:notification].email
    @campaign = params[:notification].campaign
    @notifications = @campaign.notifications.where(email:).sort_by(&:rank)

    mail(to: email, subject: @campaign.subject)
  end
end
