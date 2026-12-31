class Admin::AuthorizationRequests::RestoreSecurityProblem < ApplicationOrganizer
  before do
    context.admin_activity_name = 'authorization_request_security_problem_restored'
    context.admin_entity_key = :authorization_request
    context.authorization_request = context.ignored_security_problem.authorization_request
  end

  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize Admin::AuthorizationRequests::RestoreSecurityProblemModel,
    Admin::TrackActivity
end
