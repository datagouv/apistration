class Admin::DailyCapExceptions::CreateModel < ApplicationInteractor
  def call
    exception = context.daily_cap_exception = build_exception

    context.fail!(message: exception.errors.full_messages.to_sentence) unless exception.save

    context.admin_before_attributes = {}
    context.admin_after_attributes = exception.tracked_attributes
  end

  private

  def build_exception
    context.authorization_request.daily_cap_exceptions.build(context.daily_cap_exception_params)
  end
end
