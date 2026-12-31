class GeoipDatabaseSyncJob < ApplicationJob
  COUNTRIES = 'GeoLite2-Country'.freeze
  OPERATORS = 'GeoLite2-ASN'.freeze

  def self.storage_key(edition)
    "geoip/#{edition}.mmdb"
  end

  def perform(edition = COUNTRIES)
    ActiveStorage::Blob.service.upload(self.class.storage_key(edition), StringIO.new(MaxmindClient.new(edition).database))
  end
end
