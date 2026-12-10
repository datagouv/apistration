require 'rails_helper'

RSpec.describe 'MI - SIAF : Journal des démarches des associations, data served per scope', api: :entreprise do
  subject(:dossiers) do
    get "/v3/ministere_interieur/siaf/associations/#{siaf_association_rna_id}/dossiers",
      params: { recipient: valid_siret, context: 'test', object: 'test' },
      headers: { 'Authorization' => "Bearer #{TokenFactory.new(scopes).valid}" }

    response_json[:data][:dossiers]
  end

  before { stub_siaf_association_dossiers }

  context 'with the socle scope only' do
    let(:scopes) { %w[associations_mi_siaf] }

    it 'serves every filing with its JOAFE publication, without the repressive decision date nor the attachments' do
      expect(dossiers.first).to eq(
        type: 'Création',
        demarche: "Création d'une association loi 1901 (numérique)",
        statut: 'accepté',
        date_depot: '2023-01-19',
        date_decision: '2023-01-30',
        publication_joafe: { date: '2023-02-07', numero_parution: '20230006', numero_annonce: '2' },
        type_dissolution: nil,
        date_decision_administrative: nil
      )
      expect(dossiers.second[:publication_joafe]).to eq(date: nil, numero_parution: nil, numero_annonce: nil)
    end
  end

  context 'with the accounts scope, granted to public subsidies, public procurement and fraud' do
    let(:scopes) { %w[associations_mi_siaf associations_mi_siaf_comptes] }

    it 'serves the repressive decision date too' do
      expect(dossiers.first).to have_key(:date_decision_repressive)
    end
  end
end
