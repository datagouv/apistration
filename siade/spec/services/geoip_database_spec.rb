RSpec.describe GeoipDatabase do
  include ActiveSupport::Testing::TimeHelpers
  include GeoipDatabaseHelper

  subject(:database) { described_class.new(local_copy:) }

  let(:directory) { Dir.mktmpdir }
  let(:local_copy) { Pathname(directory).join('geoip/country.mmdb') }
  let(:content) { File.binread(GeoipDatabaseHelper::GEOIP_FIXTURE) }
  let(:published_at) { Time.zone.at(MaxMind::DB.new(content, mode: MaxMind::DB::MODE_PARAM_IS_BUFFER).metadata.build_epoch) }
  let(:french_ip) { GeoipDatabaseHelper::IPS.fetch(:france) }
  let(:bucket) { { body: content, etag: '"v1"' } }
  let(:downloads) { [] }
  let!(:threads_at_start) { Thread.list }

  before do
    stub_credential(:geoip_storage, { endpoint: 'https://s3.example.fr', region: 'fr-par', bucket: 'site', access_key_id: 'id', secret_access_key: 'secret' })
    Aws.config[:s3] = { stub_responses: { get_object: ->(request) { answer(request.params) } } }
    allow(MonitoringService.instance).to receive(:track)
    travel_to published_at + 1.day
  end

  after do
    wait_for_background_refresh
    Aws.config.delete(:s3)
    FileUtils.remove_entry(directory)
  end

  def answer(params)
    downloads << params
    return 'NotModified' if bucket[:etag] && params[:if_none_match] == bucket[:etag]

    bucket[:error] || bucket.slice(:body, :etag)
  end

  def wait_for_background_refresh
    (Thread.list - threads_at_start).each { |thread| thread.join(5) }
  end

  it 'loads the database of the bucket in the background, without holding the call that needs it' do
    expect(database.country_code(french_ip)).to be_nil

    wait_for_background_refresh

    expect(database.country_code(french_ip)).to eq('FR')
    expect(downloads.sole).to include(bucket: 'site', key: 'geoip/GeoLite2-Country.mmdb')
  end

  it 'asks the bucket again after an hour, and only downloads a new version' do
    database.country_code(french_ip)
    wait_for_background_refresh
    travel 59.minutes
    database.country_code(french_ip)
    expect(downloads.size).to eq(1)

    travel 2.minutes
    database.country_code(french_ip)
    wait_for_background_refresh

    expect(downloads.size).to eq(2)
    expect(downloads.last).to include(if_none_match: '"v1"')
    expect(MonitoringService.instance).not_to have_received(:track)

    travel 6.minutes
    database.country_code(french_ip)
    wait_for_background_refresh
    expect(downloads.size).to eq(2)
  end

  it 'keeps the version in use when the bucket no longer answers, and says so once' do
    database.refresh
    bucket[:etag] = nil
    bucket[:error] = 'ServiceUnavailable'

    2.times { database.refresh }

    expect(database.country_code(french_ip)).to eq('FR')
    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('not refreshed'), anything).once
  end

  it 'keeps the version in use when the new file is not a readable database' do
    database.refresh
    bucket.merge!(body: 'not a database', etag: '"v2"')

    database.refresh

    expect(database.country_code(french_ip)).to eq('FR')
    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('InvalidDatabaseError'), anything)
  end

  it 'restarts from its local copy when the bucket does not answer' do
    database.refresh
    bucket[:error] = 'ServiceUnavailable'
    restarted = described_class.new(local_copy:)

    restarted.refresh

    expect(restarted.country_code(french_ip)).to eq('FR')
  end

  it 'recovers from the bucket when its local copy cannot be read' do
    FileUtils.mkdir_p(local_copy)

    database.refresh

    expect(database.country_code(french_ip)).to eq('FR')
    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('Local copy'), anything).once
  end

  it 'does not download the same version again when its local copy cannot be written' do
    FileUtils.touch(File.join(directory, 'geoip'))

    2.times { database.refresh }

    expect(database.country_code(french_ip)).to eq('FR')
    expect(downloads.last).to include(if_none_match: '"v1"')
  end

  it 'knows no country, rather than failing the call or naming a wrong one, when the file is damaged' do
    french_code = content.index('FR'.b)
    { french_code => 'f'.ord, french_code + 2 => 0xC1 }.each do |position, damage|
      bucket.merge!(body: content.dup.tap { |bytes| bytes.setbyte(position, damage) }, etag: "\"#{position}\"")

      database.refresh

      expect(database.country_code(french_ip)).to be_nil
    end
  end

  it 'alerts once when calls cannot be located with the version in use' do
    bucket[:body] = content.dup.tap { |bytes| bytes.setbyte(content.index('FR'.b) + 2, 0xC1) }
    database.refresh

    2.times { database.country_code(french_ip) }

    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('not usable'), anything).once
  end

  it 'alerts once, not at each attempt, when the new version has no build date' do
    bucket[:body] = content.sub('build_epoch'.b, 'build_epocX'.b)

    3.times { database.refresh }

    expect(MonitoringService.instance).to have_received(:track).once
  end

  it 'alerts again when the local copy fails after having worked' do
    FileUtils.touch(File.join(directory, 'geoip'))
    database.refresh
    FileUtils.rm(File.join(directory, 'geoip'))
    bucket[:etag] = '"v2"'
    database.refresh
    FileUtils.remove_entry(File.join(directory, 'geoip'))
    FileUtils.touch(File.join(directory, 'geoip'))
    bucket[:etag] = '"v3"'
    database.refresh

    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('not written'), anything).twice
  end

  it 'still alerts on an outdated database after a failure of the bucket' do
    travel_to published_at + 31.days
    bucket[:error] = 'ServiceUnavailable'
    database.refresh
    bucket.delete(:error)

    database.refresh

    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('older than 30 days'), anything)
  end

  it 'alerts when the database is older than 30 days, the sign that the site no longer updates it' do
    travel_to published_at + 31.days

    database.refresh

    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('older than 30 days'), anything)
  end

  it 'knows no country, and alerts, when no credentials give access to the bucket' do
    stub_credential(:geoip_storage, nil)

    database.refresh

    expect(database.country_code(french_ip)).to be_nil
    expect(MonitoringService.instance).to have_received(:track).with('warning', a_string_including('NotConfiguredError'), anything)
  end
end
