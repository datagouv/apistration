class Admin::VersionMigrationsController < AdminController
  include Admin::VersionMigrationScoped

  before_action :set_versions, only: :index, if: -> { params[:endpoint_uid].present? }

  def index
    @endpoint_options = endpoint_options
    @endpoint_errors = params.key?(:endpoint_uid) && @versions.nil? ? ['Sélectionnez une fiche'] : []
  end

  private

  def endpoint_options
    EndpointVersions.replacing(namespace)
      .group_by { |versions| versions.endpoint.providers.map(&:name).to_sentence }
      .transform_values { |group| group.map { |versions| [versions.title, versions.uid] } }
      .sort.to_h
  end
end
