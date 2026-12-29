module Admin::ProviderScoped
  extend ActiveSupport::Concern

  included { before_action :set_provider }

  private

  def set_provider
    @provider = provider_klass.find(params.expect(:provider_dashboard_id)) || raise(ActiveRecord::RecordNotFound)
  end
end
