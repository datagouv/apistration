class Admin::UserRequests::EnsureAcceptable < ApplicationInteractor
  def call
    blocker = context.user_request.acceptance_blocker

    context.fail!(message: I18n.t("admin.user_requests.errors.#{blocker}")) if blocker
  end
end
