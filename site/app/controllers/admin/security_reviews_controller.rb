class Admin::SecurityReviewsController < AdminController
  TABS = %w[a-traiter suspendues].freeze

  before_action :load_filters

  def index
    @review = SecurityReview.new(namespace, search: @search)
    @entries = Kaminari.paginate_array(@review.entries(point: @point)).page(params[:page])
    @follow_up_updates = AdminActivity.last_changes(@entries.map(&:authorization_request), 'authorization_request_follow_up_updated')
    @suspended = AuthorizationRequest.for_api(namespace).where.not(suspended_at: nil).order(:suspended_at)
    @suspensions = AdminActivity.last_changes(@suspended, 'authorization_request_suspended')
  end

  private

  def load_filters
    filters = params.permit(:onglet, :search, :point)

    @tab = filters[:onglet].presence_in(TABS) || TABS.first
    @search = filters[:search].to_s
    @point = filters[:point].presence_in(SecurityReview.point_keys)
  end
end
