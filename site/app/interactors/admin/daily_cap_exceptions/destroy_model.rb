class Admin::DailyCapExceptions::DestroyModel < ApplicationInteractor
  def call
    exception = context.authorization_request.daily_cap_exceptions.find(context.daily_cap_exception_id)

    context.admin_before_attributes = exception.attributes.slice(*Admin::DailyCapExceptions::CreateModel::TRACKED_ATTRIBUTES).merge('id' => exception.id)
    context.admin_after_attributes = {}

    exception.destroy!
  end
end
