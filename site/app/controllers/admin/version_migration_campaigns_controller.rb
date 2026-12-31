class Admin::VersionMigrationCampaignsController < AdminController
  include Admin::VersionMigrationScoped

  before_action :set_versions, :build_campaign, only: %i[compose recipients preview create]
  before_action :skip_already_sent, only: :create
  before_action :require_usage, :set_selection, only: %i[compose recipients preview create]
  before_action :require_recipients, only: %i[compose preview create]
  before_action :return_to_form, only: :create

  def index
    @campaigns = VersionMigrationCampaign.where(api: namespace).includes(:admin).recent.page(params[:page])
    @counts = VersionMigrationNotification.reach_by_campaign(@campaigns)
  end

  def show
    @campaign = VersionMigrationCampaign.where(api: namespace).find(params.expect(:id))
    @notifications = @campaign.notifications.preload(:editor, :authorization_request)
  end

  def recipients
    render_callers(status: :ok)
  end

  def compose
    render_form(status: :ok)
  end

  def preview
    @campaign.valid? ? render_preview(status: :ok) : render_form
  end

  def create
    return render_form if @campaign.invalid?

    result = Admin::VersionMigrationCampaigns::Create.call(campaign: @campaign, selection: @selection, reviewed_digest: params[:recipients_digest], admin: true_user, namespace:)

    result.success? ? redirect_sent(result.selection) : review_again(result.selection)
  rescue ActiveRecord::RecordNotUnique
    redirect_already_sent
  end

  private

  def build_campaign
    @campaign = VersionMigrationCampaign.new(api: namespace, endpoint_uid: @versions.uid, endpoint_title: @versions.title, admin: true_user, **campaign_params)
  end

  def campaign_params
    params.fetch(:version_migration_campaign, {}).permit(:id, :subject, :body)
  end

  def skip_already_sent
    redirect_already_sent if already_sent?
  end

  def already_sent?
    VersionMigrationCampaign.exists?(@campaign.id)
  end

  def redirect_already_sent
    error_message(title: 'Cet email a déjà été envoyé')
    redirect_to admin_version_migration_campaigns_path
  end

  def require_usage
    return if @result
    return redirect_to admin_version_migrations_path(endpoint_uid: @versions.uid) if @campaign.body.nil?

    @usage_failed = @usage.failed?
    @usage.forget_failure!
    VersionUsageJob.perform_later(namespace, @versions.uid)
    @usage_expired = true
    render_form
  end

  def set_selection
    @selection = VersionMigration::Selection.new(@audience, targets: Array(params[:targets]), excluded: Array(params[:excluded]))
  end

  def require_recipients
    render_without_recipient if @selection.recipients.empty?
  end

  def render_without_recipient
    @without_recipient = true
    render_callers(status: :unprocessable_content)
  end

  def render_callers(status:)
    @endpoint_options = endpoint_options
    @endpoint_errors = []
    render 'admin/version_migrations/index', status:
  end

  def return_to_form
    render_form if params.key?(:modify)
  end

  def redirect_sent(selection)
    success_message(title: "Envoi en cours à #{helpers.t('admin.version_migrations.audience.people', count: selection.recipients.size)}")
    redirect_to admin_version_migration_campaigns_path(endpoint_uid: @versions.uid)
  end

  def review_again(selection)
    return redirect_already_sent if already_sent?

    @selection = selection
    return render_without_recipient if selection.recipients.empty?

    @recipients_changed = true
    render_preview(status: :unprocessable_content)
  end

  def render_preview(status:)
    @campaign.id ||= SecureRandom.uuid
    render :preview, status:
  end

  def render_form(status: :unprocessable_content)
    render :compose, status:
  end
end
