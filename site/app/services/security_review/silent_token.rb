class SecurityReview::SilentToken < SecurityReview::Point
  def raised?
    subject.calls_complete && subject.calls.empty? && subject.tokens.any? && subject.tokens.all? { |token| token.created_at < CallingIp::WINDOW_IN_DAYS.days.ago }
  end

  def tokens_count
    subject.tokens.size
  end

  def last_expiration
    Time.zone.at(subject.tokens.map(&:exp).max).to_date
  end
end
