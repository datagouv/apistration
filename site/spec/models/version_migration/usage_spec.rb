RSpec.describe VersionMigration::Usage do
  before { Rails.cache.clear }

  after { Rails.cache.clear }

  it 'forgets the calls counted before a new version took over the sheet' do
    versions = EndpointVersions.find('particulier', 'cnav/quotient_familial')
    described_class.new('particulier', versions).compute
    released = EndpointVersions.find('particulier', 'cnav/quotient_familial')
    allow(released).to receive(:all).and_return([released.current.with(name: 'v5'), *versions.all])

    expect(described_class.new('particulier', versions).result).to be_present
    expect(described_class.new('particulier', released).result).to be_nil
  end
end
