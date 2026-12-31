class GeoipCountries < GeoipDatabase
  STORAGE_KEY = GeoipDatabaseSyncJob::STORAGE_KEY
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/

  def code_for(ip_address)
    record_of(ip_address).dig('country', 'iso_code')&.slice(COUNTRY_CODE_FORMAT)
  end
end
