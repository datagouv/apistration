class Admin::ProviderMembers::ApplyDashboardAccess < ApplicationInteractor
  def call
    return if context.dashboard_access.nil?

    context.user.update!(provider_uids:)
  end

  private

  def provider_uids
    current = context.user.provider_uids
    member = [context.member.provider_uid]

    context.dashboard_access ? current | member : current - member
  end
end
