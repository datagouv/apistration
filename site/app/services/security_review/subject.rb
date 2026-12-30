SecurityReview::Subject = Data.define(:authorization_request, :tokens, :delegated_editors, :calls, :ignored_points, :editor_directory, :calls_complete) do
  def callable?
    authorization_request.eligible_for_token_creation? && (tokens.any? || editors_with_token.any?)
  end

  def editors_with_token
    delegated_editors.select { |editor| editor.tokens.any?(&:active?) }
  end

  def calls_count
    calls.sum(&:calls_count)
  end

  def share_of(some_calls)
    some_calls.sum(&:calls_count).fdiv(calls_count)
  end

  def country_control_replaced?
    return true if authorization_request.allowed_ip_ranges.any?

    (tokens.empty? || own_tokens_filtered_by_admin?) && editors_with_token.all? { |editor| editor.allowed_ips.any? }
  end

  def own_tokens_filtered_by_admin?
    authorization_request.allowed_ip_ranges.any? || delegated_editors.any? { |editor| editor.allowed_ips.any? }
  end

  def unlisted_tokens
    return [] if own_tokens_filtered_by_admin?

    tokens.select { |token| token.allowed_ips.empty? }
  end

  def unlisted_editors
    editors_with_token.select do |editor|
      editor.allowed_ips.empty? && editor.tokens.select(&:active?).any? { |token| token.allowed_ips.empty? }
    end
  end

  def ignored_point(key)
    ignored_points.find { |ignored_point| ignored_point.point == key }
  end
end
