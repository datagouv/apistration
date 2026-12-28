class Admin::AuthorizationRequests::CaptureReactivationAttributes < ApplicationInteractor
  def call
    context.admin_before_attributes = { 'suspended_at' => context.suspended_at }
    context.admin_after_attributes = {
      'suspended_at' => nil,
      'reason' => context.reason,
      'banned_jtis' => context.banned_jtis
    }
  end
end
