class Admin::ProviderMembers::UpdateModel < ApplicationInteractor
  def call
    context.fail!(message: context.member.errors.full_messages.to_sentence) unless context.member.update(kind: context.kind)
  end
end
