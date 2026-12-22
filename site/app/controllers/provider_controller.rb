class ProviderController < ApplicationController
  include AuthenticatedUserManagement

  helper_method :current_provider

  layout 'provider'

  protected

  def current_provider
    @current_provider ||= provider_klass.find(params[:provider_uid]) # rubocop:disable Rails/StrongParametersExpect
  end

  def user_is_provider?
    redirect_to_root unless current_user.providers_with_dashboard(namespace).any?
  end

  def user_is_current_provider?
    redirect_to_root unless current_user.providers_with_dashboard(namespace).map(&:uid).include?(params[:provider_uid])
  end

  def provider_klass
    Kernel.const_get("API#{namespace.classify}::Provider")
  end
end
