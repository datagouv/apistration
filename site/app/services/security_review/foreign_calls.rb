class SecurityReview::ForeignCalls < SecurityReview::Problem
  def raised?
    foreign_calls.any? && subject.access.refuses_calls_from_abroad?
  end

  def facts
    foreign_calls.map(&:country_code).uniq.sort
  end

  alias countries facts

  def calls_count
    foreign_calls.sum(&:calls_count)
  end

  def share
    subject.share_of(foreign_calls)
  end

  private

  def foreign_calls
    @foreign_calls ||= subject.calls.select { |call| SiadeAccess.abroad?(call.country_code) }
  end
end
