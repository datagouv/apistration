class Admin::AuthorizationRequests::CaptureSuspensionAttributes < ApplicationInteractor
  def call
    context.admin_before_attributes = { 'suspended_at' => nil }
    context.admin_after_attributes = {
      'suspended_at' => context.authorization_request.suspended_at,
      'reason' => context.reason
    }
  end
end
