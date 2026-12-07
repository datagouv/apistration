RSpec.describe Documents::Upload, :self_hosted_doc do
  describe '.call' do
    subject { described_class.call(doc_params) }

    let(:doc_params) do
      {
        filename: 'test.lol',
        content: 'much content',
        expires_in: 2.days.to_i
      }
    end

    context 'when upload works' do
      it { is_expected.to be_success }

      its(:url) do
        is_expected.to be_a_valid_self_hosted_document_url('test.lol')
      end

      its(:url_expires_in) { is_expected.to eq(2.days.to_i) }
    end

    context 'when upload does no work' do
      let(:error) { Excon::Error::ServiceUnavailable.new('whatever') }

      before do
        allow(described_class).to receive(:storage_shared_connexion).and_raise(error)
      end

      it { is_expected.to be_failure }
      its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
    end

    context 'when S3 credentials are set' do
      let(:s3_client) do
        Aws::S3::Client.new(stub_responses: true, region: 'eu-west-2', endpoint: 'https://s3.example.fr', force_path_style: true)
      end

      before do
        allow(described_class).to receive_messages(s3_credentials: { bucket: 'siade-test' }, s3_client:)
      end

      it { is_expected.to be_success }

      its(:url) { is_expected.to start_with('https://s3.example.fr/siade-test/').and include('-test.lol?').and include('X-Amz-Expires=172800') }

      its(:url_expires_in) { is_expected.to eq(2.days.to_i) }

      context 'when S3 does not answer' do
        before { s3_client.stub_responses(:put_object, 'ServiceUnavailable') }

        it { is_expected.to be_failure }
        its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
      end
    end
  end
end
