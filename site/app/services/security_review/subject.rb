SecurityReview::Subject = Data.define(:authorization_request, :access, :delegated_editors, :calls, :ignored_problems, :editor_directory, :calls_complete) do
  delegate :callers, :own_callers, to: :access

  def calls_count
    calls.sum(&:calls_count)
  end

  def share_of(some_calls)
    some_calls.sum(&:calls_count).fdiv(calls_count)
  end

  def ignored_problem(key)
    ignored_problems.find { |ignored_problem| ignored_problem.problem == key }
  end
end
