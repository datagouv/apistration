RSpec.describe GeoipDatabase do
  include ActiveSupport::Testing::TimeHelpers

  let(:storage) { ActiveStorage::Blob.service }
  let(:content) { file_fixture('geoip/geolite2_country_test.mmdb').binread }

  before do
    GeoipCountries.forget
    allow(MonitoringService.instance).to receive(:track)
    allow(storage).to receive(:download).and_return(content)
  end

  after { GeoipCountries.forget }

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
end
