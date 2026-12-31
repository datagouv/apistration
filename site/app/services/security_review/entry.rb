class SecurityReview::Entry
  delegate :authorization_request, :calls_count, to: :@subject

  def initialize(subject)
    @subject = subject
  end

  def problems
    @problems ||= SecurityReview::PROBLEMS.map { |problem| problem.new(@subject) }.select(&:pending?)
  end

  def problem(key)
    problems.find { |problem| problem.key == key }
  end

  def gravity
    SecurityReview.problem_keys.index(problems.first.key)
  end
end
