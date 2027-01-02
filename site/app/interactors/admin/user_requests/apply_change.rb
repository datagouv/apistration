class Admin::UserRequests::ApplyChange < ApplicationInteractor
  def call
    errors = context.user_request.apply(admin: context.admin)

    context.fail!(message: errors.to_sentence) if errors.any?
  end
end
