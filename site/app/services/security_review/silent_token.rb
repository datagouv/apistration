class SecurityReview::SilentToken < SecurityReview::Problem
  def raised?
    subject.calls_complete && subject.calls.empty? && subject.tokens.any? && subject.tokens.all? { |token| token.created_at < DailyCallCount::WINDOW_IN_DAYS.days.ago }
  end

  def facts
    subject.tokens.map { |token| "#{token.id} #{token.exp}" }.sort
  end

  def tokens_count
    subject.tokens.size
  end

  def last_expiration
    Time.zone.at(subject.tokens.map { |token| [token.exp, token.blacklisted_at&.to_i].compact.min }.max).to_date
  end
end
