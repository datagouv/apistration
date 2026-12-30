class Admin::ProviderIncidentNotificationsController < AdminController
  include Admin::ProviderScoped

  skip_before_action :set_provider, only: :index
  before_action :build_notification, only: %i[preview create]
  before_action :return_to_form, :skip_already_sent, :require_reviewed_recipients, only: :create

  def index
    @notifications = ProviderIncidentNotification.includes(:admin).where(namespace:).recent.page(params[:page])
  end

  def new
    @notification = ProviderIncidentNotification.new(namespace:, provider_uid: @provider.uid)
    load_members
  end

  def preview
    @notification.valid? ? render_preview(status: :ok) : render_form
  end

  def create
    result = Admin::ProviderIncidentNotifications::Create.call(notification: @notification, admin: true_user, namespace:)

    return render_form unless result.success?

    success_message(title: "Envoi en cours à #{@provider.name}")
    redirect_to admin_provider_incident_notifications_path
  rescue ActiveRecord::RecordNotUnique
    redirect_already_sent
  end

  private

  def build_notification
    @notification = ProviderIncidentNotification.new(namespace:, provider_uid: @provider.uid, admin: true_user, **notification_params)
  end

  def notification_params
    params.expect(provider_incident_notification: %i[id subject body])
  end

  def return_to_form
    render_form if params.key?(:modify)
  end

  def skip_already_sent
    redirect_already_sent if ProviderIncidentNotification.exists?(@notification.id)
  end

  def redirect_already_sent
    error_message(title: 'Cet email a déjà été envoyé')
    redirect_to admin_provider_incident_notifications_path
  end

  def require_reviewed_recipients
    return render_form if @notification.invalid?
    return if @notification.recipients_digest == params[:recipients_digest]

    @recipients_changed = true
    render_preview(status: :unprocessable_content)
  end

  def render_preview(status:)
    @notification.id ||= SecureRandom.uuid
    render :preview, status:
  end

  def render_form
    load_members
    render :new, status: :unprocessable_content
  end

  def load_members
    @members = ProviderMember.by_provider_uid([@provider.uid]).fetch(@provider.uid)
  end
end
