class Admin::DashboardsController < AdminController
  def show
    @user_requests = UserRequest.pending.for_api(namespace).includes(:requester, :target).order(:created_at)
    @subscribed = UserRequestSubscription.exists?(user: true_user, api: namespace)
  end
end
