class Admin::AuthorizationRequests::IgnoreSecurityPointModel < ApplicationInteractor
  TRACKED_ATTRIBUTES = %w[point reason known_facts expires_at].freeze

  def call
    context.fail!(message: 'Le constat a changé, relisez-le avant de l\'ignorer') if (facts - context.reviewed_facts).any?

    ignored_point.update!(
      reason: context.reason,
      known_facts: facts,
      expires_at: IgnoredSecurityPoint::DURATION.from_now,
      admin: context.admin
    )

    context.admin_after_attributes = ignored_point.attributes.slice(*TRACKED_ATTRIBUTES)
  end

  private

  def facts = context.security_point.facts

  def ignored_point
    @ignored_point ||= IgnoredSecurityPoint.find_or_initialize_by(authorization_request: context.authorization_request, point: context.security_point.key)
  end
end
