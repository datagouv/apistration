RSpec.describe DailyCapMiddleware do
  subject(:middleware) { described_class.new(app) }

  let(:app) { ->(_env) { [status, { 'X-Provider' => 'insee' }, ['payload']] } }
  let(:status) { 200 }
  let(:user) { JwtUser.new(uid: SecureRandom.uuid, jti: SecureRandom.uuid, scopes: [], iat: Time.zone.now.to_i, authorization_request_id: SecureRandom.uuid) }

  def call_endpoint
    middleware.call(
      Rack::MockRequest.env_for('http://entreprise.api.localtest.me/v3/gip_mds/unites_legales/123456789/effectifs_annuels/2024').merge(
        UserResolutionMiddleware::USER_ENV_KEY => user
      )
    )
  end

  def served_calls_out_of(attempts)
    Array.new(attempts) { call_endpoint.first }.count(status)
  end

  before do
    use_small_daily_caps
    clear_daily_cap_counters
  end

  after { clear_daily_cap_counters }

  it 'never reaches the application once the habilitation is refused' do
    reached = 0
    counting_app = lambda do |_env|
      reached += 1
      [200, {}, ['payload']]
    end

    4.times { described_class.new(counting_app).call(Rack::MockRequest.env_for('http://entreprise.api.localtest.me/v3/gip_mds/unites_legales/123456789/effectifs_annuels/2024').merge(UserResolutionMiddleware::USER_ENV_KEY => user)) }

    expect(reached).to eq(2)
  end

  [500, 502, 503, 504].each do |provider_error|
    context "when the provider fails with #{provider_error}" do
      let(:status) { provider_error }

      it 'does not charge the habilitation' do
        expect(served_calls_out_of(4)).to eq(4)
      end
    end
  end

  context 'when the call is refused for its own parameters (422)' do
    let(:status) { 422 }

    it 'charges the habilitation, broken integrations being the calls to stop' do
      expect(served_calls_out_of(4)).to eq(2)
    end
  end

  context 'when Rails raises a bad request that a later middleware renders as a 400' do
    let(:app) { ->(_env) { raise ActionController::BadRequest } }

    it 'charges the habilitation and lets the error through' do
      2.times { expect { call_endpoint }.to raise_error(ActionController::BadRequest) }

      expect(call_endpoint.first).to eq(429)
    end
  end

  context 'when a call starts before midnight in Paris and ends after' do
    let(:paris_midnight) { (DailyCapCounter.today + 1.day).in_time_zone(DailyCapCounter::TIME_ZONE) }
    let(:app) do
      lambda do |_env|
        Timecop.travel(paris_midnight + 1.second)
        [200, {}, ['payload']]
      end
    end

    after { Timecop.return }

    it 'charges the day the call arrived' do
      2.times { Timecop.travel(paris_midnight - 1.second) { call_endpoint } }

      Timecop.travel(paris_midnight - 1.second) { expect(call_endpoint.first).to eq(429) }
    end
  end

  context 'when the request is not a GET' do
    it 'does not charge the GET endpoint of the same path' do
      2.times do
        middleware.call(Rack::MockRequest.env_for('http://entreprise.api.localtest.me/v3/gip_mds/unites_legales/123456789/effectifs_annuels/2024', method: 'POST').merge(UserResolutionMiddleware::USER_ENV_KEY => user))
      end

      expect(served_calls_out_of(2)).to eq(2)
    end
  end

  context 'when the cap configuration is broken' do
    before { allow(DailyCaps).to receive(:instance).and_raise(KeyError) }

    it 'serves the call and pauses the cap' do
      allow(MonitoringService.instance).to receive(:track_with_added_context)

      expect(call_endpoint.first).to eq(200)
      expect(MonitoringService.instance).to have_received(:track_with_added_context).with('warning', 'Daily cap paused after a failure', anything, anything)
    end
  end

  context 'when the counter store fails' do
    before { allow(DailyCapCounter).to receive(:request_pool).and_return(Redis.new(url: 'redis://127.0.0.1:1')) }

    it 'serves every call, pauses the cap and tells Sentry once' do
      allow(MonitoringService.instance).to receive(:track_with_added_context)

      expect(served_calls_out_of(4)).to eq(4)
      expect(MonitoringService.instance).to have_received(:track_with_added_context)
        .with('warning', 'Daily cap paused after a failure', anything, fingerprint: ['daily_cap_paused']).once
    end

    it 'serves the call even when Sentry fails too' do
      allow(MonitoringService.instance).to receive(:track_with_added_context).and_raise(IOError)

      expect(call_endpoint.first).to eq(200)
    end
  end
end
