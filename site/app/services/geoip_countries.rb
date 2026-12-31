require 'maxmind/db'

class GeoipCountries
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/

  def self.load
    new(ActiveStorage::Blob.service.download(GeoipDatabaseSyncJob::STORAGE_KEY))
  rescue ActiveStorage::FileNotFoundError
    nil
  end

  def initialize(content)
    @database = MaxMind::DB.new(content, mode: MaxMind::DB::MODE_PARAM_IS_BUFFER)
  end

  def code_for(ip_address)
    @database.get(ip_address)&.dig('country', 'iso_code')&.slice(COUNTRY_CODE_FORMAT)
  rescue IPAddr::Error
    nil
  end
end
