class SecurityReview::ForeignCalls < SecurityReview::Problem
  def raised?
    foreign_calls.any? && !subject.country_control_replaced? && !authorization_request.security_settings&.allow_foreign_ips
  end

  def facts
    foreign_calls.map(&:country_code).uniq.sort
  end

  def calls_count
    foreign_calls.sum(&:calls_count)
  end

  def share
    subject.share_of(foreign_calls)
  end

  private

  def foreign_calls
    @foreign_calls ||= subject.calls.reject { |call| call.country_code.nil? || DailyCallCount::FRENCH_COUNTRY_CODES.include?(call.country_code) }
  end
end
