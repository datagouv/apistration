class GeoipCountries < GeoipDatabase
  STORAGE_KEY = GeoipDatabaseSyncJob.storage_key(GeoipDatabaseSyncJob::COUNTRIES)
  LOADING = Mutex.new
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/

  def code_for(ip_address)
    record_of(ip_address).dig('country', 'iso_code')&.slice(COUNTRY_CODE_FORMAT)
  end

  def in_european_union?(ip_address)
    record_of(ip_address).dig('country', 'is_in_european_union') == true
  end
end
