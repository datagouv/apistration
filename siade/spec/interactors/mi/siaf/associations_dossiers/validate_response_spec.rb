RSpec.describe MI::SIAF::AssociationsDossiers::ValidateResponse, type: :validate_response do
  subject { described_class.call(response:, provider_name: 'SIAF') }

  let(:response) { instance_double(Net::HTTPOK, code: '200', body:, to_hash: {}) }

  context 'when the association has filings' do
    let(:body) { read_payload_file('mi/siaf/associations_dossiers/valid.json') }

    it { is_expected.to be_a_success }
  end

  context 'when the association has no filing' do
    let(:body) { { id: 'W442001747', records: [] }.to_json }

    it { is_expected.to be_a_success }
  end

  context 'when a filing comes without its type' do
    let(:body) { { id: 'W442001747', records: [{ depositedAt: '2023-01-19T00:00:00Z' }] }.to_json }

    it 'is a provider error rather than a filing served without type' do
      expect(subject.errors).to include(instance_of(ProviderUnknownError))
    end
  end

  context 'when a filing comes without its deposit date' do
    let(:body) { { id: 'W442001747', records: [{ action: 'Création' }] }.to_json }

    it 'is a provider error rather than a filing served without deposit date' do
      expect(subject.errors).to include(instance_of(ProviderUnknownError))
    end
  end
end
