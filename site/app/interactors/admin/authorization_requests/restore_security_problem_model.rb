class Admin::AuthorizationRequests::RestoreSecurityProblemModel < ApplicationInteractor
  def call
    context.ignored_security_problem.destroy!

    context.admin_before_attributes = context.ignored_security_problem.attributes.slice(*IgnoredSecurityProblem::TRACKED_ATTRIBUTES)
    context.admin_after_attributes = {}
  end
end
