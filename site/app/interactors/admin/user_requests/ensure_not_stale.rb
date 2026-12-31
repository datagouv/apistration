class Admin::UserRequests::EnsureNotStale < ApplicationInteractor
  def call
    context.fail!(message: I18n.t('admin.user_requests.errors.stale')) if context.user_request.stale?
  end
end
