require 'rails_helper'

RSpec.describe 'API Particulier CNAV: Ressources scopes', api: :particulier do
  subject(:call_endpoint) do
    get '/v3/dss/ressources/identite',
      params: {
        recipient: valid_siret,
        nomNaissance: 'CHAMPION',
        'prenoms[]': 'JEAN-PASCAL',
        sexeEtatCivil: 'M',
        anneeDateNaissance: 1980,
        moisDateNaissance: 6,
        jourDateNaissance: 12,
        codeCogInseePaysNaissance: '99100',
        codeCogInseeCommuneNaissance: '17300'
      },
      headers: { 'Authorization' => "Bearer #{token}" }
  end

  RESSOURCES_SCOPES = {
    'cnav_ressources_totaux' => :totaux_mensuels,
    'cnav_ressources_revenus_activite' => :revenus_activite,
    'cnav_ressources_revenus_remplacement' => :revenus_remplacement,
    'cnav_ressources_prestations_sociales' => :prestations_sociales
  }.freeze

  before do
    stub_cnav_authenticate('ressources')
    stub_cnav_ressources
  end

  RESSOURCES_SCOPES.each do |scope, key|
    context "with the #{scope} scope as only Ressources scope" do
      let(:token) { TokenFactory.new(Scope.all - (RESSOURCES_SCOPES.keys - [scope])).valid }

      it "renders #{key} only, and the period" do
        call_endpoint

        expect(response).to have_http_status(:ok)
        expect(response_json[:data].keys).to eq([key])
        expect(response_json[:meta][:periode]).to eq(date_debut: '2025-01-01', date_fin: '2025-03-31')
      end
    end
  end
end
