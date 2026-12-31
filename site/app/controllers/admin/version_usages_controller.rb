class Admin::VersionUsagesController < AdminController
  include Admin::VersionMigrationScoped

  before_action :set_versions

  def show
    VersionUsageJob.perform_later(namespace, @versions.uid) unless @result || @usage.failed?

    render layout: false
  end

  def create
    @usage.forget_failure!

    redirect_to admin_version_migrations_path(endpoint_uid: @versions.uid)
  end
end
