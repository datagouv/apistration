RSpec.describe DailyCapMiddleware do
  subject(:middleware) { described_class.new(app) }

  let(:app) { ->(_env) { response } }
  let(:response) { [status, { 'X-Provider' => 'insee' }, ['payload']] }
  let(:status) { 200 }
  let(:user) { JwtUser.new(uid: SecureRandom.uuid, jti: SecureRandom.uuid, scopes: [], iat: Time.zone.now.to_i, authorization_request_id:) }
  let(:authorization_request_id) { SecureRandom.uuid }
  let(:endpoint) { 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise' }
  let(:env) do
    Rack::MockRequest.env_for('/v3/gip_mds/unites_legales/123456789/effectifs_annuels/2024').merge(
      UserResolutionMiddleware::USER_ENV_KEY => user,
      'action_dispatch.request.path_parameters' => { controller: 'api_entreprise/v3_and_more/gip_mds/effectifs_annuels_entreprise', action: 'show' }
    )
  end

  def crossings
    daily_cap_crossings(DailyCapCounter.today, authorization_request_id)
  end

  before { clear_daily_cap_counters }
  after { clear_daily_cap_counters }

  it 'returns the response of the application untouched, over the cap too' do
    4.times do
      served = middleware.call(env.dup)

      expect(served.zip(response)).to all(satisfy { |served_part, part| served_part.equal?(part) })
    end
  end

  [500, 502, 503, 504].each do |provider_error|
    context "when the provider fails with #{provider_error}" do
      let(:status) { provider_error }

      it 'does not charge the habilitation' do
        3.times { middleware.call(env.dup) }

        expect(crossings).to be_empty
      end
    end
  end

  context 'when the call is refused for its own parameters (422)' do
    let(:status) { 422 }

    it 'charges the habilitation, broken integrations being the calls to stop' do
      3.times { middleware.call(env.dup) }

      expect(crossings).to include(hash_including(scope: endpoint, count: 3))
    end
  end

  context 'when Rails raises a bad request that a later middleware renders as a 400' do
    let(:app) { ->(_env) { raise ActionController::BadRequest } }

    it 'charges the habilitation and lets the error through' do
      3.times { expect { middleware.call(env.dup) }.to raise_error(ActionController::BadRequest) }

      expect(crossings).to include(hash_including(scope: endpoint, count: 3))
    end
  end

  context 'when a call starts before midnight in Paris and ends after' do
    let(:paris_midnight) { (DailyCapCounter.today + 1.day).in_time_zone(DailyCapCounter::TIME_ZONE) }
    let(:app) do
      lambda do |_env|
        Timecop.travel(paris_midnight + 1.second)
        response
      end
    end

    after { Timecop.return }

    it 'charges the day the call arrived' do
      arrival_day = DailyCapCounter.today

      3.times { Timecop.travel(paris_midnight - 1.second) { middleware.call(env.dup) } }

      expect(daily_cap_crossings(arrival_day, authorization_request_id)).to include(hash_including(scope: endpoint, count: 3))
    end
  end

  context 'when the counter store fails' do
    let(:broken_store) { Redis.new(url: 'redis://127.0.0.1:1') }

    before { allow(DailyCapCounter).to receive(:request_pool).and_return(broken_store) }

    it 'serves the call, pauses the measurement and tells Sentry once' do
      allow(MonitoringService.instance).to receive(:track_with_added_context)

      3.times { expect(middleware.call(env.dup)).to eq(response) }

      expect(MonitoringService.instance).to have_received(:track_with_added_context)
        .with('warning', 'Daily cap measurement paused: counter store failed', anything, fingerprint: ['daily_cap_measurement_paused']).once
    end

    it 'serves the call even when Sentry fails too' do
      allow(MonitoringService.instance).to receive(:track_with_added_context).and_raise(IOError)

      expect(middleware.call(env.dup)).to eq(response)
    end
  end
end
