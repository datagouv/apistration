RSpec.describe CountDailyCallsJob do
  let(:authorization_request) { create(:authorization_request, :validated) }
  let(:countries) { instance_double(GeoipCountries) }

  before do
    allow(GeoipCountries).to receive(:load).and_return(countries)
    allow(countries).to receive(:code_for) { |ip| { '192.0.2.10' => 'FR', '198.51.100.20' => 'DE' }[ip] }
  end

  def call_api(ip_address, moment: Date.yesterday.noon, count: 1, caller: authorization_request, **)
    count.times { create(:access_log, token: caller.tokens.first, authorization_request_id: caller.id, ip: ip_address, timestamp: moment, **) }
  end

  def aggregates
    DailyCallCount.order(:day, :ip).pluck(:day, :ip, :calls_count, :country_code)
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

  it 'counts an IPv4 address written as IPv6 with the same address in IPv4' do
    call_api('192.0.2.10')
    call_api('::ffff:192.0.2.10')
    call_api('2001:db8::1')

    described_class.new.perform

    expect(aggregates).to eq([[Date.yesterday, '192.0.2.10', 2, 'FR'], [Date.yesterday, '2001:db8::1', 1, nil]])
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

  it 'counts apart two habilitations calling from the same IP on the same day' do
    other = create(:authorization_request, :validated)
    call_api('192.0.2.10', count: 2)
    call_api('192.0.2.10', caller: other)

    described_class.new.perform

    expect(DailyCallCount.pluck(:authorization_request_id, :calls_count)).to contain_exactly([authorization_request.id, 2], [other.id, 1])
  end

  it 'counts apart the calls of each token of a habilitation' do
    second_token = create(:token, authorization_request:, intitule: authorization_request.intitule)
    call_api('192.0.2.10', count: 2)
    call_api('192.0.2.10', token: second_token)

    described_class.new.perform

    expect(DailyCallCount.pluck(:token_id, :calls_count)).to contain_exactly([authorization_request.tokens.first.id, 2], [second_token.id, 1])
  end

  it 'counts the calls refused to a valid token, for a missing right or FranceConnect token, whether siade answers 401 or 403' do
    call_api('192.0.2.10', status: '401')
    call_api('198.51.100.20', status: '403')

    described_class.new.perform

    expect(aggregates.map(&:second)).to eq(%w[192.0.2.10 198.51.100.20])
  end

  it 'leaves out the calls refused because the token had expired, not those it made before' do
    authorization_request.tokens.first.update!(exp: 2.days.ago.noon.to_i)
    call_api('192.0.2.10', status: '401', moment: 2.days.ago.noon - 1.minute)
    call_api('198.51.100.20', status: '401', moment: 2.days.ago.noon + 1.minute)

    described_class.new.perform

    expect(aggregates.map(&:second)).to eq(%w[192.0.2.10])
  end

  it 'applies the same rule to the token of an editor calling for the habilitation' do
    call_api('192.0.2.10', status: '401', token: nil, token_id: create(:editor_token).id)
    call_api('198.51.100.20', status: '401', token: nil, token_id: create(:editor_token, :expired).id)

    described_class.new.perform

    expect(aggregates.map(&:second)).to eq(%w[192.0.2.10])
  end

  it 'adds the calls logged after the first count of a day, even when a night was missed' do
    call_api('192.0.2.10')
    described_class.new.perform
    call_api('198.51.100.20')

    Timecop.freeze(3.days.from_now) { described_class.new.perform }

    expect(aggregates.map(&:second)).to eq(%w[192.0.2.10 198.51.100.20])
  end

  it 'counts the other days when one fails, then fails to be run again' do
    call_api('192.0.2.10', moment: 2.days.ago)
    call_api('198.51.100.20')
    allow(CountedDay).to receive(:record).and_call_original
    allow(CountedDay).to receive(:record).with(Date.yesterday).and_raise(ActiveRecord::QueryCanceled)

    expect { described_class.new.perform }.to raise_error(ActiveRecord::QueryCanceled)

    expect(aggregates).to eq([[2.days.ago.to_date, '192.0.2.10', 1, 'FR']])
  end

  it 'covers the 90 days once each of them is counted, and no longer after a missed night' do
    call_api('192.0.2.10')
    expect(DailyCallCount.covers_window?).to be(false)

    described_class.new.perform
    expect(DailyCallCount.covers_window?).to be(true)

    Timecop.freeze(2.days.from_now) { expect(DailyCallCount.covers_window?).to be(false) }
  end

  it 'purges the counts older than 90 days, not those of the 90th day' do
    [90, 91].each { |age| create(:daily_call_count, day: age.days.ago.to_date) }
    CountedDay.record(90.days.ago.to_date)

    described_class.new.perform

    expect(DailyCallCount.pluck(:day)).to eq([90.days.ago.to_date])
  end

  it 'keeps the counts without country while the IP database is missing, then fills it in' do
    call_api('198.51.100.20', moment: 10.days.ago)
    allow(GeoipCountries).to receive(:load).and_return(nil)
    allow(MonitoringService.instance).to receive(:track)
    described_class.new.perform
    expect(aggregates).to eq([[10.days.ago.to_date, '198.51.100.20', 1, nil]])
    expect(DailyCallCount.countries_known?).to be(false)
    expect(MonitoringService.instance).to have_received(:track).with(/GeoLite2/, level: :error)

    allow(GeoipCountries).to receive(:load).and_return(countries)
    described_class.new.perform
    expect(aggregates).to eq([[10.days.ago.to_date, '198.51.100.20', 1, 'DE']])
  end
end
