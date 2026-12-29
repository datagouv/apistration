class Admin::ProviderMembers::CreateModel < ApplicationInteractor
  def call
    member = ProviderMember.new(user: context.user, provider_uid: context.provider.uid, kind: context.kind)
    context.member = member

    context.fail!(message: member.errors.map(&:message).to_sentence) unless member.save
  end
end
