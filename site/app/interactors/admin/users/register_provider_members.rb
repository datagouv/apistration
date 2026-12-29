class Admin::Users::RegisterProviderMembers < ApplicationInteractor
  def call
    missing_provider_uids.each do |provider_uid|
      context.user.provider_members.create!(provider_uid:, kind: 'other')
    end
  end

  private

  def missing_provider_uids
    context.user.provider_uids.compact_blank - context.user.provider_members.pluck(:provider_uid)
  end
end
