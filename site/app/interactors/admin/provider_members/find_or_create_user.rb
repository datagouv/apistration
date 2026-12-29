class Admin::ProviderMembers::FindOrCreateUser < ApplicationInteractor
  def call
    user = User.find_or_initialize_by_email(context.email)
    context.user = user

    context.fail!(message: user.errors.full_messages.to_sentence) unless user.persisted? || user.save
  end
end
