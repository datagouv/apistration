class Admin::AuthorizationRequests::EnsureFactsReviewed < ApplicationInteractor
  def call
    return if (context.security_problem.facts - context.reviewed_facts).empty?

    context.fail!(message: "Le constat a changé, relisez-le avant de l'ignorer")
  end
end
