RSpec.describe GeoipCountries do
  it 'is absent while no database was stored' do
    ActiveStorage::Blob.service.delete(GeoipDatabaseSyncJob::STORAGE_KEY)

    expect(described_class.load).to be_nil
  end

  it 'gives the country of an IP from the stored database, nothing for an unknown or unreadable one' do
    database = Rails.root.join('../siade/spec/fixtures/geoip/geolite2_country_test.mmdb').binread
    ActiveStorage::Blob.service.upload(GeoipDatabaseSyncJob::STORAGE_KEY, StringIO.new(database))

    expect(['203.0.113.1', '192.0.2.10', ''].map { |ip| described_class.load.code_for(ip) }).to eq(['FR', nil, nil])
  ensure
    ActiveStorage::Blob.service.delete(GeoipDatabaseSyncJob::STORAGE_KEY)
  end
end
