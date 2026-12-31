class Admin::SecurityReviewsController < AdminController
  TABS = %w[a-traiter ignores suspendues].freeze

  before_action :load_filters

  def index
    load_pending
    load_set_aside
  end

  private

  def load_filters
    filters = params.permit(:onglet, :search, :problem, :tri)

    @tab = filters[:onglet].presence_in(TABS) || TABS.first
    @search = filters[:search].to_s
    @sort = filters[:tri].presence_in(SecurityReview::SORTS.keys) || SecurityReview::SORTS.keys.first
    @problem = filters[:problem].presence_in(SecurityReview.problem_keys)
  end

  def load_pending
    @review = SecurityReview.new(namespace, search: @search, sort: @sort)
    @entries = page_of(@review.entries(problem: @problem))
    @follow_up_updates = AdminActivity.last_changes(@entries.map(&:authorization_request), 'authorization_request_follow_up_updated')
  end

  def page_of(entries)
    pages = Kaminari.paginate_array(entries)

    pages.page(params[:page].to_i.clamp(1, [pages.page(1).total_pages, 1].max))
  end

  def load_set_aside
    @ignored_problems = SecurityReview.ignored_problems(namespace)
    @suspended = AuthorizationRequest.for_api(namespace).where.not(suspended_at: nil).order(:suspended_at)
    @suspensions = AdminActivity.last_changes(@suspended, 'authorization_request_suspended')
  end
end
