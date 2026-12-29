class AdminController < ApplicationController
  include AuthenticatedUserManagement

  before_action :user_is_admin?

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
