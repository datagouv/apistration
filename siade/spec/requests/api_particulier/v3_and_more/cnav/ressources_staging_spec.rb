require 'rails_helper'

RSpec.describe 'API Particulier CNAV: Ressources mocks on staging', api: :particulier do
  subject(:call_endpoint) do
    get '/v3/dss/ressources/identite',
      params: {
        recipient: valid_siret,
        nomNaissance:,
        'prenoms[]': prenoms,
        sexeEtatCivil: sexe_etat_civil,
        anneeDateNaissance: date_naissance[0],
        moisDateNaissance: date_naissance[1],
        jourDateNaissance: date_naissance[2],
        codeCogInseePaysNaissance: '99100'
      },
      headers: { 'Authorization' => "Bearer #{TokenFactory.new(Scope.all).valid}" }
  end

  let(:nomNaissance) { 'Martin' }
  let(:prenoms) { 'alice' }
  let(:sexe_etat_civil) { 'F' }
  let(:date_naissance) { [1985, 6, 15] }

  def mocked_payload(file)
    JSON.parse(YAML.load_file(MockDataBackend::PAYLOADS_ROOT.join('api_particulier_v3_cnav_ressources_with_civility', file))['payload'])
  end

  context 'when on staging' do
    before { allow(Rails.env).to receive_messages(local?: false, staging?: true) }

    it 'serves the mocked person without resources as is' do
      call_endpoint

      expect(response).to have_http_status(:ok)
      expect(response_json).to eq(mocked_payload('200-identite-sans-ressources.yaml').deep_symbolize_keys)
    end

    context 'with the mocked person who has resources' do
      let(:nomNaissance) { 'Dupont' }
      let(:prenoms) { %w[jean charlie] }
      let(:sexe_etat_civil) { 'M' }
      let(:date_naissance) { [1980, 1, 1] }

      it 'serves the mocked payload as is, every list included' do
        call_endpoint

        expect(response_json).to eq(mocked_payload('200-identite-cas-nominal.yaml').deep_symbolize_keys)
      end
    end

    context 'with the mocked unknown person' do
      let(:nomNaissance) { 'Lefebvre' }
      let(:prenoms) { 'claire' }
      let(:sexe_etat_civil) { 'M' }
      let(:date_naissance) { [1980, 1, 1] }

      it 'serves the unidentified person error' do
        call_endpoint

        expect(response).to have_http_status(:unprocessable_content)
        expect(response_json).to eq(mocked_payload('404.yaml').deep_symbolize_keys)
      end
    end
  end
end
