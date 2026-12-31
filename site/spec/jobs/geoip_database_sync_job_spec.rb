require 'rails_helper'
require 'rubygems/package'

RSpec.describe GeoipDatabaseSyncJob do
  let(:archive_url) { 'https://download.maxmind.com/geoip/databases/GeoLite2-Country/download' }
  let(:signed_url) { 'https://storage.example.test/GeoLite2-Country.tar.gz' }
  let(:key_read_by_siade) { 'geoip/GeoLite2-Country.mmdb' }
  let(:storage) { ActiveStorage::Blob.service }
  let(:archive) { archive_with('GeoLite2-Country_20261229/GeoLite2-Country.mmdb' => 'new database') }
  let(:checksum) { Digest::SHA256.hexdigest(archive) }

  before do
    allow(AdminApientreprise).to receive(:credentials).and_return(geolite2: { account_id: 42, license_key: 'license' })
    stub_request(:get, archive_url).with(query: { suffix: 'tar.gz' }, basic_auth: %w[42 license]).to_return(status: 302, headers: { 'Location' => signed_url })
    stub_request(:get, archive_url).with(query: { suffix: 'tar.gz.sha256' }, basic_auth: %w[42 license]).to_return { { body: "#{checksum}  GeoLite2-Country_20261229.tar.gz\n" } }
    stub_request(:get, signed_url).to_return { { body: archive } }
    storage.upload(key_read_by_siade, StringIO.new('previous database'))
  end

  after { storage.delete(key_read_by_siade) }

  def archive_with(files)
    tar = StringIO.new(''.b)
    Gem::Package::TarWriter.new(tar) do |writer|
      files.each { |name, content| writer.add_file_simple(name, 0o644, content.bytesize) { |file| file.write(content) } }
    end

    ActiveSupport::Gzip.compress(tar.string)
  end

  def stored_database
    storage.download(key_read_by_siade)
  end

  it 'replaces the database siade reads in the bucket' do
    described_class.new.perform

    expect(stored_database).to eq('new database')
  end

  it 'does not give the MaxMind license to the storage host it is redirected to' do
    described_class.new.perform

    expect(a_request(:get, signed_url).with { |request| request.headers.exclude?('Authorization') }).to have_been_made
  end

  it 'keeps the previous database when the archive does not match its checksum' do
    stub_request(:get, archive_url).with(query: { suffix: 'tar.gz.sha256' }).to_return(body: "#{'0' * 64}  GeoLite2-Country.tar.gz")

    expect { described_class.new.perform }.to raise_error(MaxmindClient::ChecksumMismatchError)
    expect(stored_database).to eq('previous database')
  end

  it 'keeps the previous database when MaxMind refuses the download' do
    stub_request(:get, archive_url).with(query: { suffix: 'tar.gz' }).to_return(status: 429)

    expect { described_class.new.perform }.to raise_error(Faraday::TooManyRequestsError)
    expect(stored_database).to eq('previous database')
  end

  it 'does not write the signed URL of the storage host in the error, hence in the logs' do
    stub_request(:get, signed_url).to_return(status: 503)

    expect { described_class.new.perform }.to raise_error(Faraday::ServerError) { |error|
      expect(error.message).not_to include('storage.example.test')
    }
  end

  it 'keeps the previous database when the archive holds none' do
    archive.replace(archive_with('GeoLite2-Country_20261229/LICENSE.txt' => 'license'))

    expect { described_class.new.perform }.to raise_error(MaxmindClient::DatabaseMissingFromArchiveError)
    expect(stored_database).to eq('previous database')
  end

  it 'stores the database of network operators under a key of its own, leaving that of siade alone' do
    operators_url = 'https://download.maxmind.com/geoip/databases/GeoLite2-ASN/download'
    operators_archive = archive_with('GeoLite2-ASN_20261229/GeoLite2-ASN.mmdb' => 'operators database')
    stub_request(:get, operators_url).with(query: { suffix: 'tar.gz' }, basic_auth: %w[42 license]).to_return(body: operators_archive)
    stub_request(:get, operators_url).with(query: { suffix: 'tar.gz.sha256' }, basic_auth: %w[42 license]).to_return(body: Digest::SHA256.hexdigest(operators_archive))

    described_class.new.perform(*Rails.application.config_for(:schedule, env: 'production').dig(:geoip_operators_sync, :args))

    expect(storage.download('geoip/GeoLite2-ASN.mmdb')).to eq('operators database')
    expect(stored_database).to eq('previous database')
  ensure
    storage.delete('geoip/GeoLite2-ASN.mmdb')
  end
end
