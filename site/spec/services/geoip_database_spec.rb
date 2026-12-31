RSpec.describe GeoipDatabase do
  include ActiveSupport::Testing::TimeHelpers

  let(:storage) { ActiveStorage::Blob.service }
  let(:content) { file_fixture('geoip/geolite2_country_test.mmdb').binread }

  before do
    [GeoipCountries, GeoipOperators].each(&:forget)
    allow(MonitoringService.instance).to receive(:track)
    allow(storage).to receive(:download).and_return(content)
  end

  after { [GeoipCountries, GeoipOperators].each(&:forget) }

  it 'downloads the database once a day, however many times it is read' do
    travel_to Time.zone.local(2026, 6, 15, 12)
    3.times { expect(GeoipCountries.current.code_for('203.0.113.1')).to eq('FR') }
    travel 23.hours
    GeoipCountries.current
    expect(storage).to have_received(:download).once

    travel 2.hours
    GeoipCountries.current
    expect(storage).to have_received(:download).twice
  end

  it 'does without the database, says so and tries again 5 minutes later, when the bucket does not answer' do
    travel_to Time.zone.local(2026, 6, 15, 12)
    allow(storage).to receive(:download).and_raise(Errno::ECONNREFUSED)
    expect(GeoipCountries.current).to be_nil
    travel 4.minutes
    expect(GeoipCountries.current).to be_nil
    expect(MonitoringService.instance).to have_received(:track).with(a_string_including('ECONNREFUSED'), level: :error).once

    allow(storage).to receive(:download).and_return(content)
    travel 2.minutes
    expect(GeoipCountries.current.code_for('203.0.113.1')).to eq('FR')
  end

  it 'gives up on a storage that accepts the connection and never answers' do
    stub_const('GeoipDatabase::LOADING_LIMIT', 0.1)
    allow(storage).to receive(:download) { Queue.new.pop(timeout: 10) }

    expect(GeoipCountries.current).to be_nil
    expect(MonitoringService.instance).to have_received(:track).with(a_string_including('Timeout::Error'), level: :error).once
  end

  it 'keeps the database of the day before when it cannot be refreshed' do
    travel_to Time.zone.local(2026, 6, 15, 12)
    GeoipCountries.current
    travel 25.hours
    allow(storage).to receive(:download).and_raise(Errno::ECONNREFUSED)

    2.times { expect(GeoipCountries.current.code_for('203.0.113.1')).to eq('FR') }
    expect(MonitoringService.instance).to have_received(:track).once
  end

  it 'reads the operators while the countries are still loading' do
    started = Queue.new
    answer = Queue.new
    allow(storage).to receive(:download).with(GeoipCountries::STORAGE_KEY) do
      started << true
      answer.pop
    end
    allow(storage).to receive(:download).with(GeoipOperators::STORAGE_KEY).and_return(file_fixture('geoip/geolite2_asn_test.mmdb').binread)
    countries = Thread.new { GeoipCountries.current }
    started.pop

    expect(GeoipOperators.current).to be_present
    expect(countries).to be_alive
    answer << content
    expect(countries.value.code_for('203.0.113.1')).to eq('FR')
  end
end
