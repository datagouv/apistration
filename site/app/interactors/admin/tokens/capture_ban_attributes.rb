class Admin::Tokens::CaptureBanAttributes < ApplicationInteractor
  def call
    context.admin_before_attributes = { 'blacklisted_at' => context.token.blacklisted_at_before_last_save }
    context.admin_after_attributes = {
      'blacklisted_at' => context.token.blacklisted_at,
      'comment' => context.comment
    }
  end
end
