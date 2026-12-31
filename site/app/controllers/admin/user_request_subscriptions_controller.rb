class Admin::UserRequestSubscriptionsController < AdminController
  def update
    subscribed = params[:subscribed] == '1'
    result = Admin::UserRequestSubscriptions::Update.call(subscribed:, admin: true_user, namespace:)

    flash_result(result, subscribed ? t('.subscribed') : t('.unsubscribed'))
    redirect_to admin_dashboard_path
  end
end
