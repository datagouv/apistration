class Admin::DashboardsController < AdminController
  TELEX_LENGTH = 10

  def show
    @user_requests = UserRequest.pending.for_api(namespace).includes(:requester, :target).order(:created_at)
    @subscribed = UserRequestSubscription.exists?(user: true_user, api: namespace)
    @telex_entries = TelexEntry.visible_from(namespace).recent.limit(TELEX_LENGTH)
  end
end
