RSpec.describe 'Daily cap per habilitation', api: :entreprise do
  let(:authorization_request) { AuthorizationRequest.create!(siret: '12345678901234', external_id: '4242') }
  let(:token_record) do
    Token.create!(
      iat: 1.day.ago.to_i,
      exp: 1.year.from_now.to_i,
      scopes: Scope.all,
      authorization_request_model_id: authorization_request.id
    )
  end
  let(:jwt) { TokenFactory.new(Scope.all).valid(uid: token_record.id) }
  let(:headers_params) { { 'Authorization' => "Bearer #{jwt}" } }
  let(:annual_headcount_url) { '/v3/gip_mds/unites_legales/123456789/effectifs_annuels/2024' }
  let(:monthly_headcount_url) { '/v3/gip_mds/etablissements/12345678901234/effectifs_mensuels/01/annee/2024' }
  let(:insee_url) { '/v3/insee/sirene/etablissements/12345678901234' }
  let(:served_without_mandatory_params) { 422 }
  let(:today) { DailyCapCounter.today }
  let(:paris_midnight) { (today + 1.day).in_time_zone(DailyCapCounter::TIME_ZONE) }
  let(:paris_noon) { today.in_time_zone(DailyCapCounter::TIME_ZONE).change(hour: 12) }

  def call(url, times: 1)
    Array.new(times) do
      get(url, headers: headers_params)
      response.status
    end
  end

  def refused_with_limit
    return unless response.status == 429

    error = response.parsed_body.dig('errors', 0)
    error['meta']['limite_journaliere'] if error['code'] == '00431'
  end

  before do
    use_small_daily_caps
    Rack::Attack.reset!
    clear_daily_cap_counters
  end

  after do
    Rack::Attack.reset!
    clear_daily_cap_counters
  end

  it 'serves the calls within the endpoint cap and refuses the next ones until midnight in Paris' do
    Timecop.freeze(paris_noon) do
      expect(call(annual_headcount_url, times: 2)).to all(eq(served_without_mandatory_params))

      call(annual_headcount_url)

      seconds_to_midnight = (paris_midnight - paris_noon).to_i
      expect(refused_with_limit).to eq(2)
      expect(response.headers['Retry-After']).to eq(seconds_to_midnight.to_s)
      expect(response.headers).not_to have_key('RateLimit-Reset')
      expect(response.parsed_body.dig('errors', 0, 'meta')).to include('reinitialisation' => paris_midnight.iso8601, 'retry_in' => seconds_to_midnight)
    end
  end

  it 'refuses any endpoint of the API once the habilitation reached the total of its API' do
    Timecop.freeze(paris_noon) do
      expect(call(annual_headcount_url, times: 2) + call(monthly_headcount_url)).to all(eq(served_without_mandatory_params))

      call(monthly_headcount_url)

      expect(refused_with_limit).to eq(3)
    end
  end

  it 'serves the habilitation again after midnight in Paris, not after midnight UTC' do
    Timecop.freeze(paris_midnight - 1.minute) do
      call(annual_headcount_url, times: 3)
      expect(refused_with_limit).to eq(2)
    end

    Timecop.freeze(paris_midnight + 1.minute) do
      expect(call(annual_headcount_url)).to eq([served_without_mandatory_params])
    end
  end

  it 'tells Sentry once per day and per cap, however many calls it refuses' do
    allow(MonitoringService.instance).to receive(:track_blocked_call)

    Timecop.freeze(paris_noon) { call(annual_headcount_url, times: 5) }

    expect(MonitoringService.instance).to have_received(:track_blocked_call)
      .with(/daily cap of 2 reached on api_entreprise_v3_gip_mds_effectifs_annuels_entreprise: DataPass 4242/, anything, anything).once
  end

  it 'serves every call as usual when the counter store is down' do
    allow(DailyCapCounter).to receive(:request_pool).and_return(Redis.new(url: 'redis://127.0.0.1:1'))

    Timecop.freeze(paris_noon) do
      expect(call(annual_headcount_url, times: 4)).to all(eq(served_without_mandatory_params))
    end
  end

  context 'with exceptions granted in the back-office' do
    def grant(scope, daily_limit, starts_on: today, ends_on: today + 1.month)
      DailyCapException.create!(authorization_request:, scope:, daily_limit:, starts_on:, ends_on:, reason: 'campagne_nationale')
    end

    it 'raises the endpoint cap to the granted limit, and the total of its API by as much' do
      grant('api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', 5)

      Timecop.freeze(paris_noon) do
        expect(call(annual_headcount_url, times: 5)).to all(eq(served_without_mandatory_params))

        call(annual_headcount_url)
        expect(refused_with_limit).to eq(5)

        expect(call(monthly_headcount_url)).to eq([served_without_mandatory_params])
        call(monthly_headcount_url)
        expect(refused_with_limit).to eq(6)
      end
    end

    it 'raises the total alone to the granted limit when the exception is on the total' do
      grant('api_entreprise_total', 6)

      Timecop.freeze(paris_noon) do
        expect(call(annual_headcount_url, times: 2) + call(monthly_headcount_url, times: 2)).to all(eq(served_without_mandatory_params))

        call(annual_headcount_url)
        expect(refused_with_limit).to eq(2)

        expect(call(insee_url, times: 2)).not_to include(429)
      end

      Timecop.freeze(paris_noon + 2.minutes) do
        call(insee_url)
        expect(refused_with_limit).to eq(6)
      end
    end

    it 'stops raising the cap once the exception has ended' do
      grant('api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', 5, starts_on: today - 1.month, ends_on: today - 1.day)

      Timecop.freeze(paris_noon) do
        call(annual_headcount_url, times: 3)

        expect(refused_with_limit).to eq(2)
      end
    end
  end
end
