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

  def filtered_by_admin_list?
    [authorization_request.allowed_ip_ranges, *delegated_editors.map(&:allowed_ips)].any?(&:present?)
  end

  def unlisted_tokens
    return [] if filtered_by_admin_list?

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
