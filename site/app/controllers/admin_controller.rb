class AdminController < ApplicationController
  include AuthenticatedUserManagement

  skip_before_action :require_recent_authentication_to_impersonate
  before_action :user_is_admin?
  before_action :require_recent_authentication

  layout 'admin'

  private

  def user_is_admin?
    redirect_to_root unless true_user.admin?
  end

  def flash_result(result, title)
    if result.success?
      success_message(title:)
    else
      error_message(title: result.message)
    end
  end

  def provider_klass
    Kernel.const_get("API#{namespace.classify}::Provider")
  end
end
