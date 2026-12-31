class SecurityReview::Subjects
  include Enumerable

  TOKEN_COLUMNS = %i[id authorization_request_model_id created_at exp blacklisted_at allowed_ips].freeze

  def initialize(authorization_requests, namespace)
    @authorization_requests = authorization_requests.includes(:security_settings)
    @editor_directory = SecurityReview::EditorDirectory.new(namespace)
  end

  def each
    @authorization_requests.each { |authorization_request| yield build(authorization_request) }
  end

  private

  def build(authorization_request)
    id = authorization_request.id
    editors = delegations.fetch(id, []).map(&:editor)

    SecurityReview::Subject.new(
      authorization_request:,
      access: SiadeAccess.new(authorization_request, tokens: tokens.fetch(id, []), delegated_editors: editors),
      delegated_editors: editors,
      calls: calls.fetch(id, []),
      ignored_problems: ignored_problems.fetch(id, []),
      editor_directory: @editor_directory,
      calls_complete: calls_complete?
    )
  end

  def tokens
    @tokens ||= Token.active.select(*TOKEN_COLUMNS).where(authorization_request_model_id: ids).group_by(&:authorization_request_model_id)
  end

  def delegations
    @delegations ||= EditorDelegation.active.includes(editor: :tokens).where(authorization_request_id: ids).group_by(&:authorization_request_id)
  end

  def calls
    @calls ||= DailyCallCount.in_window
      .where(authorization_request_id: ids)
      .group(:authorization_request_id, :token_id, :ip, :country_code)
      .select(:authorization_request_id, :token_id, :ip, :country_code, 'sum(calls_count) AS calls_count')
      .group_by(&:authorization_request_id)
  end

  def ignored_problems
    @ignored_problems ||= IgnoredSecurityProblem.unexpired.where(authorization_request_id: ids).group_by(&:authorization_request_id)
  end

  def calls_complete?
    return @calls_complete if defined?(@calls_complete)

    @calls_complete = DailyCallCount.covers_window?
  end

  def ids
    @ids ||= @authorization_requests.map(&:id)
  end
end
