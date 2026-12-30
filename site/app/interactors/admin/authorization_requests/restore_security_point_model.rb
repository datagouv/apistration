class Admin::AuthorizationRequests::RestoreSecurityPointModel < ApplicationInteractor
  def call
    context.ignored_security_point.destroy!

    context.admin_before_attributes = context.ignored_security_point.attributes.slice(*IgnoredSecurityPoint::TRACKED_ATTRIBUTES)
    context.admin_after_attributes = {}
  end
end
