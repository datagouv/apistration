RSpec.describe GIPMDS::ServiceCivique::MakeRequest, type: :make_request do
  subject { described_class.call(params:, operation_id: 'api_particulier_v3_gip_mds_service_civique_with_civility', provider_name: 'GIP-MDS') }

  let(:params) do
    {
      nom_naissance: 'DUPONT',
      prenoms: %w[MARIE LOUISE],
      annee_date_naissance: 1998,
      mois_date_naissance: 3,
      jour_date_naissance: 15
    }
  end

  it { is_expected.to be_a_success }

  it 'serves the mocked payload matching the identity' do
    expect(subject.status).to eq(200)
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
