class Admin::AuthorizationRequests::IgnoreSecurityProblemModel < ApplicationInteractor
  def call
    ignored_problem.update!(
      reason: context.reason,
      known_facts: context.security_problem.facts,
      expires_at: IgnoredSecurityProblem::DURATION.from_now,
      admin: context.admin
    )

    context.admin_after_attributes = ignored_problem.attributes.slice(*IgnoredSecurityProblem::TRACKED_ATTRIBUTES)
  end

  private

  def ignored_problem
    @ignored_problem ||= IgnoredSecurityProblem.find_or_initialize_by(authorization_request: context.authorization_request, problem: context.security_problem.key)
  end
end
