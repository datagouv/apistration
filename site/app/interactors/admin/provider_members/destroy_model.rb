class Admin::ProviderMembers::DestroyModel < ApplicationInteractor
  def call
    context.member.destroy!
  end
end
