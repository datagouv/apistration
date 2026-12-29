class GeoipDatabaseSyncJob < ApplicationJob
  STORAGE_KEY = 'geoip/GeoLite2-Country.mmdb'.freeze

  def perform
    ActiveStorage::Blob.service.upload(STORAGE_KEY, StringIO.new(MaxmindClient.new.country_database))
  end
end
