RSpec.describe 'Daily cap per habilitation, measured without blocking', api: :entreprise do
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
  let(:today) { DailyCapCounter.today }
  let(:paris_noon) { today.in_time_zone(DailyCapCounter::TIME_ZONE) + 12.hours }

  def call(url, times: 1)
    times.times { get url, headers: headers_params }
  end

  def report(day)
    daily_cap_crossings(day, authorization_request.id)
  end

  before do
    Rack::Attack.reset!
    clear_daily_cap_counters
  end

  after do
    Rack::Attack.reset!
    clear_daily_cap_counters
  end

  it 'serves every call over the endpoint cap as it would without the cap, and reports the calls it would have refused' do
    Timecop.freeze(paris_noon) do
      call(annual_headcount_url, times: 2)
      within_cap_response = [response.status, response.body]

      call(annual_headcount_url)

      expect([response.status, response.body]).to eq(within_cap_response)
      expect(report(today)).to include(
        hash_including(scope: 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', datapass_id: '4242', limit: 2, count: 3, would_block: 1)
      )
    end
  end

  it 'reports nothing while the habilitation stays within its caps' do
    Timecop.freeze(paris_noon) do
      call(annual_headcount_url, times: 2)

      expect(report(today)).to be_empty
    end
  end

  it 'counts every endpoint of the habilitation against the total cap of its API' do
    Timecop.freeze(paris_noon) do
      call(annual_headcount_url, times: 2)
      call(monthly_headcount_url, times: 2)

      expect(report(today)).to contain_exactly(
        hash_including(scope: 'api_entreprise_total', limit: 3, count: 4, would_block: 1)
      )
    end
  end

  it 'starts a new count at midnight in Paris, not at midnight UTC' do
    paris_midnight = (today + 1.day).in_time_zone(DailyCapCounter::TIME_ZONE)

    Timecop.freeze(paris_midnight - 1.minute) { call(annual_headcount_url, times: 3) }
    Timecop.freeze(paris_midnight + 1.minute) { call(annual_headcount_url, times: 3) }

    endpoint = 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise'
    expect(report(today)).to include(hash_including(scope: endpoint, count: 3))
    expect(report(today + 1.day)).to include(hash_including(scope: endpoint, count: 3))
  end

  it 'still serves the call when the counter store is down' do
    Timecop.freeze(paris_noon) do
      call(annual_headcount_url)
      healthy_response = [response.status, response.body]

      allow(DailyCapCounter).to receive(:request_pool).and_return(Redis.new(url: 'redis://127.0.0.1:1'))
      call(annual_headcount_url)

      expect([response.status, response.body]).to eq(healthy_response)
    end
  end

  context 'with exceptions granted in the back-office' do
    def grant(scope, daily_limit, starts_on: today, ends_on: today + 1.month)
      DailyCapException.create!(authorization_request:, scope:, daily_limit:, starts_on:, ends_on:, reason: 'campagne_nationale')
    end

    it 'raises the endpoint cap and the total of its API by as much' do
      grant('api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', 5)

      Timecop.freeze(paris_noon) do
        call(annual_headcount_url, times: 5)
        expect(report(today)).to be_empty

        call(annual_headcount_url, times: 2)
        expect(report(today)).to contain_exactly(
          hash_including(scope: 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', limit: 5, count: 7),
          hash_including(scope: 'api_entreprise_total', limit: 6, count: 7)
        )
      end
    end

    it 'raises the total alone when the exception is on the total' do
      grant('api_entreprise_total', 10)

      Timecop.freeze(paris_noon) do
        call(annual_headcount_url, times: 10)
        expect(report(today)).to contain_exactly(hash_including(scope: 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', limit: 2, count: 10))

        call(annual_headcount_url)
        expect(report(today)).to include(hash_including(scope: 'api_entreprise_total', limit: 10, count: 11))
      end
    end

    it 'stops raising the cap once the exception has ended' do
      grant('api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', 5, starts_on: today - 1.month, ends_on: today - 1.day)

      Timecop.freeze(paris_noon) do
        call(annual_headcount_url, times: 3)

        expect(report(today)).to include(hash_including(scope: 'api_entreprise_v3_gip_mds_effectifs_annuels_entreprise', limit: 2, count: 3))
      end
    end
  end
end
