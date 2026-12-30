class Admin::SecurityReviewsController < AdminController
  TABS = %w[a-traiter ignores suspendues].freeze

  before_action :load_filters

  def index
    load_pending
    load_set_aside
  end

  private

  def load_filters
    filters = params.permit(:onglet, :search, :point)

    @tab = filters[:onglet].presence_in(TABS) || TABS.first
    @search = filters[:search].to_s
    @point = filters[:point].presence_in(SecurityReview.point_keys)
  end

  def load_pending
    @review = SecurityReview.new(namespace, search: @search)
    @entries = Kaminari.paginate_array(@review.entries(point: @point)).page(params[:page])
    @follow_up_updates = AdminActivity.last_changes(@entries.map(&:authorization_request), 'authorization_request_follow_up_updated')
  end

  def load_set_aside
    @ignored_points = SecurityReview.ignored_points(namespace)
    @suspended = AuthorizationRequest.for_api(namespace).where.not(suspended_at: nil).order(:suspended_at)
    @suspensions = AdminActivity.last_changes(@suspended, 'authorization_request_suspended')
  end
end
