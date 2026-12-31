class Admin::VersionMigrationsController < AdminController
  include Admin::VersionMigrationScoped

  before_action :set_versions, only: :index, if: -> { params[:endpoint_uid].present? }

  def index
    @endpoint_options = endpoint_options
    @endpoint_errors = params.key?(:endpoint_uid) && @versions.nil? ? ['Sélectionnez une fiche'] : []
  end
end
