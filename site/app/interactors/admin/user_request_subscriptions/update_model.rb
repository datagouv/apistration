class Admin::UserRequestSubscriptions::UpdateModel < ApplicationInteractor
  def call
    context.admin_before_attributes = tracked_attributes

    context.subscribed ? subscriptions.find_or_create_by!({}) : subscriptions.destroy_all

    context.admin_after_attributes = tracked_attributes
  end

  private

  def subscriptions
    UserRequestSubscription.where(user: context.admin, api: context.namespace)
  end

  def tracked_attributes
    { 'subscribed' => subscriptions.exists? }
  end
end
