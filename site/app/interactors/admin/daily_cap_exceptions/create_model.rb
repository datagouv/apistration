class Admin::DailyCapExceptions::CreateModel < ApplicationInteractor
  TRACKED_ATTRIBUTES = %w[scope daily_limit starts_on ends_on reason comment].freeze

  def call
    context.daily_cap_exception = context.authorization_request.daily_cap_exceptions.build(context.daily_cap_exception_params)

    context.fail!(message: error_message) unless context.daily_cap_exception.save

    context.admin_before_attributes = {}
    context.admin_after_attributes = context.daily_cap_exception.attributes.slice(*TRACKED_ATTRIBUTES).merge('id' => context.daily_cap_exception.id)
  end

  private

  def error_message
    context.daily_cap_exception.errors.full_messages.to_sentence
  end
end
