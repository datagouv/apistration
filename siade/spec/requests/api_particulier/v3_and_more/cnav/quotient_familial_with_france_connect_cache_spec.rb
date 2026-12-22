RSpec.describe 'API Particulier: CNAV: Quotient Familial with FranceConnect cache' do
  let(:recipient) { valid_siret(:recipient) }
  let(:year) { Time.zone.today.year - 1 }

  before do
    host! 'particulier.api.localtest.me'

    mock_valid_france_connect_checktoken(scopes: %i[cnaf_quotient_familial])
    stub_cnav_authenticate('quotient_familial_v2')
    stub_quotient_familial_equal_to_requested_month
  end

  [3, 4].each do |version|
    describe "v#{version}" do
      it 'serves the quotient familial of each requested month' do
        expect(quotient_familial(version, annee: year, mois: 3)).to include(valeur: 3, annee: year, mois: 3)
        expect(quotient_familial(version, annee: year, mois: 9)).to include(valeur: 9, annee: year, mois: 9)
      end

      it 'serves the requested month after a call without period' do
        quotient_familial(version)

        expect(quotient_familial(version, annee: year, mois: 9)).to include(valeur: 9, annee: year, mois: 9)
      end

      it 'serves the requested year after a call for the same month of another year' do
        quotient_familial(version, annee: year, mois: 1)

        expect(quotient_familial(version, annee: year + 1, mois: 1)).to include(annee: year + 1, mois: 1)
      end

      it 'serves a period already requested from the cache' do
        quotient_familial(version, annee: year, mois: 3)

        expect(quotient_familial(version, annee: year, mois: 3)).to include(valeur: 3, mois: 3)
        expect(response.headers['X-Response-Cached'].to_s).to eq('true')
        expect(a_request(:get, cnav_url('quotient_familial_v2')).with(query: hash_including({}))).to have_been_made.once
      end

      it 'rejects a malformed year' do
        request_quotient_familial(version, annee: { x: year })

        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  def quotient_familial(version, period = {})
    request_quotient_familial(version, period)

    expect(response).to have_http_status(:ok)

    response_json.dig(:data, :quotient_familial)
  end

  def request_quotient_familial(version, period)
    get "/v#{version}/dss/quotient_familial/france_connect",
      params: { recipient:, **period },
      headers: { 'Authorization' => 'Bearer super_valid_token' }
  end

  def stub_quotient_familial_equal_to_requested_month
    payload = JSON.parse(read_payload_file('cnav/quotient_familial_v2/make_request_valid.json'))

    stub_request(:get, cnav_url('quotient_familial_v2')).with(query: hash_including({})).to_return do |request|
      {
        status: 200,
        body: payload.merge('quotientFamilial' => request.uri.query_values['moisDemande'].to_i).to_json,
        headers: { 'X-APISECU-FD' => '00810011' }
      }
    end
  end
end
