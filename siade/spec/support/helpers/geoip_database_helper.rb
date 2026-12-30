module GeoipDatabaseHelper
  GEOIP_FIXTURE = Rails.root.join('spec/fixtures/geoip/geolite2_country_test.mmdb')
  IPS = {
    france: '203.0.113.1',
    reunion: '203.0.113.65',
    germany: '203.0.113.129',
    netherlands: '198.51.100.1',
    unknown: '192.0.2.1'
  }.freeze

  def use_geoip_test_database
    storage = instance_double(GeoipDatabaseStorage)
    allow(storage).to receive(:download_unless_known).and_yield(File.binread(GEOIP_FIXTURE))
    use_geoip_database(storage)
  end

  def use_no_geoip_database
    storage = instance_double(GeoipDatabaseStorage)
    allow(storage).to receive(:download_unless_known).and_raise(GeoipDatabaseStorage::NotConfiguredError)
    use_geoip_database(storage)
  end

  def control_foreign_ips(mode)
    allow(Rails.configuration).to receive(:foreign_ips).and_return({ mode: })
  end

  private

  def use_geoip_database(storage)
    database = GeoipDatabase.new(local_copy: Pathname(Dir.mktmpdir).join('country.mmdb'), storage:)
    database.refresh
    allow(GeoipDatabase).to receive(:current).and_return(database)
  end
end
