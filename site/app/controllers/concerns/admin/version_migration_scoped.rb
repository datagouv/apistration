module Admin::VersionMigrationScoped
  extend ActiveSupport::Concern

  private

  def set_versions
    @versions = EndpointVersions.find(namespace, params.expect(:endpoint_uid))
    raise EndpointVersions.endpoint_class(namespace).not_found(@versions.uid) if @versions.old.empty?

    @usage = VersionMigration::Usage.new(namespace, @versions)
    set_callers
  end

  def set_callers
    @result = @usage.result
    @callers = VersionMigration::Callers.new(namespace, @versions, @result.calls) if @result
  end
end
