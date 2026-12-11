RSpec.describe CNAV::Ressources::MakeRequest, type: :make_request do
  describe '.call' do
    subject { described_class.call(params:, operation_id: 'api_particulier_v3_cnav_ressources_with_civility', provider_name: 'Sécurité sociale') }

    let(:params) do
      {
        nom_naissance: 'Dupont',
        prenoms: %w[jean charlie],
        annee_date_naissance: 1980,
        mois_date_naissance: 1,
        jour_date_naissance: 1,
        code_cog_insee_pays_naissance: '99100',
        sexe_etat_civil: 'M'
      }
    end

    it { is_expected.to be_a_success }

    it 'serves the mocked payload matching the identity' do
      expect(subject.status).to eq(200)
    end

    context 'with an unknown person' do
      let(:params) do
        {
          nom_naissance: 'Inconnu',
          code_cog_insee_pays_naissance: '99100',
          sexe_etat_civil: 'F'
        }
      end

      it { is_expected.to be_a_failure }

      it 'emits the declared not found error' do
        expect(subject.errors.first.title).to eq('Personne non trouvée')
      end
    end

    context 'when outside staging and test environments' do
      before do
        allow(Rails.env).to receive_messages(staging?: false, test?: false)
      end

      it 'raises EndpointNotYetImplemented' do
        expect { subject }.to raise_error(MockedInteractor::EndpointNotYetImplemented)
      end
    end
  end
end
