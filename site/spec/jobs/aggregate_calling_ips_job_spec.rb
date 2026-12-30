RSpec.describe AggregateCallingIpsJob do
  let(:authorization_request) { create(:authorization_request, :validated) }
  let(:countries) { instance_double(GeoipCountries) }

  before do
    allow(GeoipCountries).to receive(:load).and_return(countries)
    allow(countries).to receive(:code_for) { |ip| { '192.0.2.10' => 'FR', '198.51.100.20' => 'DE' }[ip] }
  end

  def call_api(ip_address, moment: Date.yesterday.noon, count: 1)
    count.times { create(:access_log, token: authorization_request.tokens.first, authorization_request_id: authorization_request.id, ip: ip_address, timestamp: moment) }
  end

  def aggregates
    CallingIp.order(:day, :ip).pluck(:day, :ip, :calls_count, :country_code)
  end

  it 'counts the calls of each habilitation by day and IP, with the country of the IP' do
    call_api('192.0.2.10', count: 2)
    call_api('198.51.100.20')
    call_api('192.0.2.10', moment: 89.days.ago)

    described_class.new.perform

    expect(aggregates).to eq([
      [89.days.ago.to_date, '192.0.2.10', 1, 'FR'],
      [Date.yesterday, '192.0.2.10', 2, 'FR'],
      [Date.yesterday, '198.51.100.20', 1, 'DE']
    ])
  end

  it 'counts a call around midnight on its day in Paris' do
    call_api('192.0.2.10', moment: Date.yesterday.beginning_of_day + 5.minutes)

    described_class.new.perform

    expect(aggregates.map(&:first)).to eq([Date.yesterday])
  end

  it 'gives the same counts when it runs again, plus the calls logged late the day before' do
    call_api('192.0.2.10', count: 2)
    described_class.new.perform
    call_api('192.0.2.10')

    2.times { described_class.new.perform }

    expect(aggregates).to eq([[Date.yesterday, '192.0.2.10', 3, 'FR']])
  end

  it 'leaves out the calls of the day, those of no known habilitation and those older than 90 days' do
    call_api('192.0.2.10', moment: Time.current)
    call_api('192.0.2.10', moment: 92.days.ago)
    create(:access_log, token: nil, authorization_request_id: SecureRandom.uuid, ip: '192.0.2.10', timestamp: 1.day.ago)

    described_class.new.perform

    expect(aggregates).to be_empty
  end

  it 'purges the counts older than 90 days' do
    create(:calling_ip, day: 91.days.ago.to_date)

    described_class.new.perform

    expect(CallingIp.count).to eq(0)
  end

  it 'keeps the counts without country while the IP database is missing, then fills it in' do
    call_api('198.51.100.20')
    allow(GeoipCountries).to receive(:load).and_return(nil)
    described_class.new.perform
    expect(aggregates).to eq([[Date.yesterday, '198.51.100.20', 1, nil]])

    allow(GeoipCountries).to receive(:load).and_return(countries)
    described_class.new.perform
    expect(aggregates).to eq([[Date.yesterday, '198.51.100.20', 1, 'DE']])
  end
end
