class SecurityReview
  POINTS = [
    SecurityReview::FollowUp,
    SecurityReview::ForeignCalls,
    SecurityReview::WideRange,
    SecurityReview::SilentToken,
    SecurityReview::UnlinkedEditor,
    SecurityReview::NoIpList
  ].freeze

  def self.point_keys
    POINTS.map(&:key)
  end

  def initialize(namespace, search: nil, authorization_requests: AuthorizationRequest.all)
    @namespace = namespace
    @search = search.to_s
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
      .sort_by { |entry| [entry.gravity, -entry.calls_count, entry.authorization_request.id] }
  end

  def reviewed
    searched.and(AuthorizationRequest.eligible_for_token_creation.or(AuthorizationRequest.needing_follow_up))
  end

  def searched
    return @authorization_requests if @search.blank?

    @authorization_requests.matching(@search).or(@authorization_requests.where(id: CallingIp.within(@search).select(:authorization_request_id)))
  end
end
