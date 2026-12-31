class SecurityReview::SilentToken < SecurityReview::Problem
  def raised?
    subject.calls_complete && silent_tokens.any?
  end

  def facts
    silent_tokens.map { |token| "#{token.id} #{token.exp}" }.sort
  end

  def silent_tokens_count
    silent_tokens.size
  end

  def tokens_count
    subject.own_callers.size
  end

  def last_expiration
    Time.zone.at(silent_tokens.map { |token| [token.exp, token.blacklisted_at&.to_i].compact.min }.max).to_date
  end

  private

  def silent_tokens
    @silent_tokens ||= subject.own_callers.map(&:token).select { |token| token.created_at < DailyCallCount::WINDOW_IN_DAYS.days.ago && calling_token_ids.exclude?(token.id) }
  end

  def calling_token_ids
    @calling_token_ids ||= subject.calls.to_set(&:token_id)
  end
end
