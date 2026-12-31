module VersionMigrationMailersCommons
  extend ActiveSupport::Concern

  included do
    before_action :attach_logos

    helper :version_migration
  end

  def notify
    @campaign = params[:campaign]
    @notifications = @campaign.notifications.where(email: params[:email]).preload(authorization_request: :organization).sort_by { |notification| -notification.total }

    mail(to: params[:email], subject: @campaign.subject)
  end
end
