require 'rails_helper'

RSpec.describe 'API Particulier CNAV: Quotient Familial calcul and validité periods', api: :particulier do
  include ActiveSupport::Testing::TimeHelpers

  subject(:quotient_familial) do
    get "/v#{version}/dss/quotient_familial/identite",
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
      headers: { 'Authorization' => "Bearer #{yes_jwt}" }

    response_json[:data][:quotient_familial]
  end

  before do
    stub_cnav_authenticate('quotient_familial_v2')
    stub_cnav_valid('quotient_familial_v2', provider_label:)
    travel_to(Time.zone.local(2026, 7, 15))
  end

  context 'with v3' do
    let(:version) { 3 }

    context 'when the CAF answers' do
      let(:provider_label) { 'CNAF' }

      it 'keeps serving the CAF validité period as calcul period' do
        expect(quotient_familial).to eq(
          fournisseur: 'CNAF',
          valeur: 464,
          annee: 2026,
          mois: 7,
          annee_calcul: 2021,
          mois_calcul: 3
        )
      end
    end

    context 'when the MSA answers' do
      let(:provider_label) { 'MSA' }

      it 'serves the MSA calcul period' do
        expect(quotient_familial).to eq(
          fournisseur: 'MSA',
          valeur: 464,
          annee: 2026,
          mois: 7,
          annee_calcul: 2026,
          mois_calcul: 7
        )
      end
    end
  end

  context 'with v4' do
    let(:version) { 4 }

    context 'when the CAF answers' do
      let(:provider_label) { 'CNAF' }

      it 'serves the validité period and no calcul period' do
        expect(quotient_familial).to eq(
          fournisseur: 'CNAF',
          valeur: 464,
          annee: 2026,
          mois: 7,
          annee_calcul: nil,
          mois_calcul: nil,
          annee_validite: 2021,
          mois_validite: 3
        )
      end
    end

    context 'when the MSA answers' do
      let(:provider_label) { 'MSA' }

      it 'serves the calcul period and no validité period' do
        expect(quotient_familial).to eq(
          fournisseur: 'MSA',
          valeur: 464,
          annee: 2026,
          mois: 7,
          annee_calcul: 2026,
          mois_calcul: 7,
          annee_validite: nil,
          mois_validite: nil
        )
      end
    end
  end
end
