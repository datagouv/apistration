class Admin::VersionMigrationCampaigns::LockSheet < ApplicationInteractor
  def call
    connection = VersionMigrationCampaign.connection
    connection.execute("SELECT pg_advisory_xact_lock(hashtext(#{connection.quote(lock_name)}))")
  end

  private

  def lock_name
    ['version_migration', context.campaign.api, context.campaign.endpoint_uid].join(':')
  end
end
