class GeoipOperators < GeoipDatabase
  STORAGE_KEY = GeoipDatabaseSyncJob.storage_key(GeoipDatabaseSyncJob::OPERATORS)
  LOADING = Mutex.new

  def name_for(ip_address)
    record_of(ip_address)['autonomous_system_organization']
  end
end
