class Admin::UserRequests::ReviewModel < ApplicationInteractor
  def call
    context.admin_before_attributes = tracked_attributes

    review

    context.admin_after_attributes = tracked_attributes.merge('user_request_id' => user_request.id)
  end

  private

  def user_request = context.user_request

  def review
    return if user_request.update(reviewer: context.admin, reviewed_at: Time.zone.now, **context.review_attributes)

    context.fail!(message: user_request.errors.full_messages.to_sentence)
  end

  def tracked_attributes
    user_request.attributes.slice('status', 'refusal_reason')
  end
end
