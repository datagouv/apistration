class SecurityReview
  POINTS = [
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

  def self.point_keys
    POINTS.map(&:key)
  end

  def self.ignored_points(namespace)
    ignored = IgnoredSecurityPoint.unexpired.where(authorization_request: AuthorizationRequest.for_api(namespace)).includes(:admin, :authorization_request).order(:expires_at)
    listed = new(namespace, authorization_requests: AuthorizationRequest.where(id: ignored.map(&:authorization_request_id))).entries.index_by(&:authorization_request)

    ignored.reject { |ignored_point| listed[ignored_point.authorization_request]&.point(ignored_point.point) }
  end

  def initialize(namespace, search: nil, sort: nil, authorization_requests: AuthorizationRequest.all)
    @namespace = namespace
    @search = search.to_s
    @sort = SORTS.fetch(sort, SORTS['gravite'])
    @authorization_requests = authorization_requests.for_api(namespace)
  end

  def entries(point: nil)
    return all_entries unless self.class.point_keys.include?(point)

    all_entries.select { |entry| entry.point(point) }
  end

  def counts
    @counts ||= self.class.point_keys.index_with { |key| entries(point: key).size }
  end

  private

  def all_entries
    @all_entries ||= SecurityReview::Subjects.new(reviewed, @namespace)
      .map { |subject| SecurityReview::Entry.new(subject) }
      .select { |entry| entry.points.any? }
      .sort_by { |entry| [*@sort.call(entry), entry.authorization_request.id] }
  end

  def reviewed
    searched.and(AuthorizationRequest.eligible_for_token_creation.or(AuthorizationRequest.needing_follow_up))
  end

  def searched
    return @authorization_requests if @search.blank?

    @authorization_requests.matching(@search).or(@authorization_requests.where(id: CallingIp.within(@search).select(:authorization_request_id)))
  end
end
