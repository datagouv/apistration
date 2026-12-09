RSpec.describe CNAV::Ressources, type: :retriever_organizer do
  subject { described_class.call(params:, operation_id: 'api_particulier_v3_cnav_ressources_with_civility', recipient: '13002526500013') }

  let(:params) do
    {
      nom_naissance: 'Dupont',
      prenoms: %w[jean charlie],
      annee_date_naissance: 1980,
      mois_date_naissance: 1,
      jour_date_naissance: 1,
      code_cog_insee_pays_naissance: '99100',
      sexe_etat_civil:,
      request_id: SecureRandom.uuid
    }
  end

  let(:sexe_etat_civil) { 'M' }

  describe 'valid params' do
    before do
      allow(Rails.env).to receive(:staging?).and_return(true)
    end

    it { is_expected.to be_a_success }

    it 'retrieves the mocked resources' do
      expect(subject.mocked_data[:payload].dig('data', 'revenus_activite')).to be_present
    end
  end

  describe 'invalid params' do
    let(:sexe_etat_civil) { 'invalid' }

    it { is_expected.to be_a_failure }
  end
end
