class SecurityReview::SilentToken < SecurityReview::Problem
  def raised?
    subject.calls_complete && silent_tokens.any?
  end

  def facts
    silent_tokens.map { |token| "#{token.id} #{token.exp}" }.sort
  end

  def silent_tokens
    @silent_tokens ||= subject.own_callers.map(&:token).select { |token| token.created_at < DailyCallCount::WINDOW_IN_DAYS.days.ago && calling_token_ids.exclude?(token.id) }
  end

  def end_of_validity(token)
    Time.zone.at([token.exp, token.blacklisted_at&.to_i].compact.min).to_date
  end

  private

  def calling_token_ids
    @calling_token_ids ||= subject.calls.to_set(&:token_id)
  end
end
