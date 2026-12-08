require 'rails_helper'

RSpec.describe 'MI - SIAF : Associations, data served per scope', api: :entreprise do
  subject(:call_endpoint) do
    get "/v3/ministere_interieur/siaf/associations/#{siaf_association_rna_id}",
      params: { recipient: valid_siret, context: 'test', object: 'test' },
      headers: { 'Authorization' => "Bearer #{TokenFactory.new(scopes).valid}" }
  end

  let(:association) { response_json[:data] }
  let(:association_payload) do
    payload = JSON.parse(read_payload_file('mi/siaf/associations/valid.json'))
    fondation = JSON.parse(read_payload_file('mi/siaf/fondations/valid.json'))

    payload.merge(
      fondation.slice('persons', 'publicSubsidyYears', 'publicGenerosityYears', 'foreignFinancingYears'),
      'files' => file_types.each_with_index.map { |type_file, index| payload['files'].first.merge('id' => "file-#{index}", 'typeFile' => type_file) }
    ).to_json
  end
  let(:file_types) { ['Statuts', 'Règlement intérieur', 'Comptes', "Rapport d'activité", 'Procès verbal', 'Décision administrative', 'Dirigeants'] }

  before { stub_siaf_association(body: association_payload) }

  context 'with the socle scope only, granted to the Dites-le-nous une fois and public subsidies use cases' do
    let(:scopes) { %w[associations_mi_siaf] }

    it 'serves the directors in office with their function, the statutes and internal rules, nothing reserved to other use cases' do
      call_endpoint

      expect(response).to have_http_status(:ok)
      expect(association[:dirigeants]).to eq([{ nom: 'DUPONT', prenom: 'Marie', fonction: 'Président', qualite: "Membre du conseil d'administration" }])
      expect(association).not_to have_key(:beneficiaires_effectifs)
      expect(association).not_to have_key(:personnes_morales_liees)
      expect(association).not_to have_key(:patrimoine)
      expect(association[:situation_financiere]).to eq(annees_subventions_publiques: [2024, 2025], annees_liberalites: [])
      expect(association[:documents].pluck(:type)).to eq(['Statuts', 'Règlement intérieur'])
    end
  end

  context 'with the accounts scope, granted to public subsidies, public procurement and fraud' do
    let(:scopes) { %w[associations_mi_siaf associations_mi_siaf_comptes] }

    it 'serves the accounts, activity reports and linked legal entities, but not the beneficial owners' do
      call_endpoint

      expect(association).not_to have_key(:beneficiaires_effectifs)
      expect(association[:personnes_morales_liees]).to eq(fondees: [], siegeant: [])
      expect(association[:situation_financiere].keys).to eq(%i[annees_subventions_publiques annees_liberalites periodes_autorisation_appel_generosite_publique comptes_annuels])
      expect(association[:documents].pluck(:type)).to eq(['Statuts', 'Règlement intérieur', 'Comptes', "Rapport d'activité"])
    end
  end

  context 'with the beneficial owners scope, granted to public procurement and fraud' do
    let(:scopes) { %w[associations_mi_siaf associations_mi_siaf_comptes associations_mi_siaf_beneficiaires_effectifs] }

    it 'serves the full identity of every person, those who left office too' do
      call_endpoint

      expect(association[:beneficiaires_effectifs].pluck(:nom)).to contain_exactly('DUPONT', 'MARTIN')
      expect(association[:beneficiaires_effectifs].first).to include(date_naissance: '1975-04-12', nationalite: 'France')
    end
  end

  context 'with the control scope, granted to fraud only' do
    let(:scopes) { %w[associations_mi_siaf associations_mi_siaf_comptes associations_mi_siaf_beneficiaires_effectifs associations_mi_siaf_controle] }

    it 'serves the patrimony, public generosity, foreign financing and every attachment' do
      call_endpoint

      expect(association[:patrimoine]).to eq(liberalites: [], biens_immobiliers: [])
      expect(association[:situation_financiere]).to include(annees_appel_generosite_publique: [2024], annees_financements_etrangers: [2023])
      expect(association[:documents].pluck(:type)).to eq(file_types)
    end
  end

  describe 'a served attachment' do
    let(:scopes) { %w[associations_mi_siaf] }
    let(:file_types) { %w[Statuts] }

    it 'gives a download link through the associations proxy, carrying neither the token nor the file id in clear' do
      call_endpoint

      document = association[:documents].first

      expect(document).not_to have_key(:scope)
      expect(document[:url]).to start_with('http://test.entreprise.api.gouv.fr/proxy/siaf/associations/download/')
      expect(document[:url]).not_to include('file-0')
    end
  end
end
