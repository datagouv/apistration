require 'rails_helper'

RSpec.describe 'API Particulier CNAV: provider error code of a 404 in access logs', api: :particulier do
  let(:identity_params) do
    {
      recipient: valid_siret,
      nomNaissance: 'CHAMPION',
      'prenoms[]': 'JEAN-PASCAL',
      sexeEtatCivil: 'M',
      anneeDateNaissance: 1980,
      moisDateNaissance: 6,
      jourDateNaissance: 12,
      codeCogInseePaysNaissance: '99100',
      codeCogInseeCommuneNaissance: '17300'
    }
  end

  before { allow(LogStasher).to receive(:build_logstash_event).and_call_original }

  [
    ['participation_familiale_eaje', 40_422, '23003', 'CNAF'],
    ['revenu_solidarite_active', 40_422, '23003', 'CNAF'],
    ['foyer_rsa', 40_440, '37003', 'CNAV']
  ].each do |api, provider_code, error_code, provider|
    it "logs the CNAV code #{provider_code} on #{api}, without exposing it nor logging the CNAV message" do
      stub_cnav_authenticate(api)
      stub_request(:get, cnav_url(api)).with(query: hash_including({})).to_return(
        status: 404,
        headers: { 'X-APISECU-FD' => CNAV::RetrieverOrganizer::REGIME_CODE_FROM_LABEL['CNAF'] },
        body: { errorCode: provider_code, error: 'CNAV free-form message' }.to_json
      )

      get "/v3/dss/#{api}/identite", params: identity_params, headers: { 'Authorization' => "Bearer #{yes_jwt}" }

      expect(response).to have_http_status(:not_found)
      expect(response_json[:errors].first).to include(code: error_code, meta: { provider:, origin: 'CNAF' })
      expect(response.body).not_to include(provider_code.to_s)
      expect(LogStasher).to have_received(:build_logstash_event).with(
        hash_including(parameters: hash_including(error_code:, provider_error_code: provider_code.to_s)), anything
      )
      expect(LogStasher).not_to have_received(:build_logstash_event).with(
        satisfy { |payload| payload.to_s.include?('free-form') }, anything
      )
    end
  end
end
