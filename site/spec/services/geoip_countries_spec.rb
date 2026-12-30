RSpec.describe GeoipCountries do
  it 'is absent while no database was stored' do
    ActiveStorage::Blob.service.delete(GeoipDatabaseSyncJob::STORAGE_KEY)

    expect(described_class.load).to be_nil
  end
end
