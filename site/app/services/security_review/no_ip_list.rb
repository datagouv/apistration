class SecurityReview::NoIpList < SecurityReview::Problem
  def raised?
    authorization_request.allowed_ip_ranges.empty? && (unlisted_tokens_count.positive? || editors.any?)
  end

  def facts
    [*subject.unlisted_tokens, *subject.unlisted_editor_tokens].map(&:id).sort
  end

  def unlisted_tokens_count
    subject.unlisted_tokens.size
  end

  def tokens_count
    subject.tokens.size
  end

  def editors
    subject.unlisted_editors
  end
end
