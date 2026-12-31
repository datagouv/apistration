class SecurityReview
  PROBLEMS = [
    SecurityReview::FollowUp,
    SecurityReview::ForeignCalls,
    SecurityReview::WideRange,
    SecurityReview::SilentToken,
    SecurityReview::UnlinkedEditor,
    SecurityReview::NoIpList
  ].freeze

  SORTS = {
    'gravite' => ->(entry) { [entry.gravity, -entry.calls_count] },
    'appels' => ->(entry) { [-entry.calls_count, entry.gravity] }
  }.freeze

  def self.problem_keys
    PROBLEMS.map(&:key)
  end

  def self.ignored_problems(namespace)
    ignored = IgnoredSecurityProblem.unexpired.where(authorization_request: AuthorizationRequest.for_api(namespace)).includes(:admin, :authorization_request).order(:expires_at)
    listed = new(namespace, authorization_requests: AuthorizationRequest.where(id: ignored.map(&:authorization_request_id))).entries.index_by(&:authorization_request)

    ignored.reject { |ignored_problem| listed[ignored_problem.authorization_request]&.problem(ignored_problem.problem) }
  end

  def initialize(namespace, search: nil, sort: nil, authorization_requests: AuthorizationRequest.all)
    @namespace = namespace
    @search = search.to_s
    @sort = SORTS.fetch(sort, SORTS['gravite'])
    @authorization_requests = authorization_requests.for_api(namespace)
  end

  def entries(problem: nil)
    return all_entries unless self.class.problem_keys.include?(problem)

    all_entries.select { |entry| entry.problem(problem) }
  end

  def counts
    @counts ||= self.class.problem_keys.index_with { |key| entries(problem: key).size }
  end

  private

  def all_entries
    @all_entries ||= SecurityReview::Subjects.new(reviewed, @namespace)
      .map { |subject| SecurityReview::Entry.new(subject) }
      .select { |entry| entry.problems.any? }
      .sort_by { |entry| [*@sort.call(entry), entry.authorization_request.id] }
  end

  def reviewed
    searched.and(AuthorizationRequest.eligible_for_token_creation.or(AuthorizationRequest.needing_follow_up))
  end

  def searched
    return @authorization_requests if @search.blank?

    @authorization_requests.matching(@search).or(@authorization_requests.where(id: DailyCallCount.within(@search).select(:authorization_request_id)))
  end
end
