class Admin::ProviderMembers::CaptureAttributes < ApplicationInteractor
  def call
    context.admin_after_attributes = context.member.tracked_attributes
  end
end
