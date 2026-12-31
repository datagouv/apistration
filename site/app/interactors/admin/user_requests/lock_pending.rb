class Admin::UserRequests::LockPending < ApplicationInteractor
  def call
    context.user_request.target_lock!
    context.user_request.lock!

    context.fail!(message: I18n.t('admin.user_requests.errors.already_reviewed')) unless context.user_request.pending?
  end
end
