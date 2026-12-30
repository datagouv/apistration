module ProviderIncidentMailersCommons
  extend ActiveSupport::Concern

  included { skip_before_action :attach_logos, raise: false }

  def notify
    notification = params[:notification]

    mail(
      from: "#{api_full_name} <#{team_email}>",
      to: team_email,
      cc: notification.recipient_emails,
      subject: notification.subject,
      body: notification.body,
      content_type: 'text/plain'
    )
  end

  private

  def team_email
    I18n.t("api_#{namespace}.team_email")
  end
end
