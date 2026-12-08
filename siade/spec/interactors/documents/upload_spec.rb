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
        allow(DocumentStorage::Swift).to receive(:connexion).and_raise(error)
      end

      it { is_expected.to be_failure }
      its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
    end

    context 'when OVH authentication answers 502 Bad Gateway' do
      before do
        allow(DocumentStorage::Swift).to receive(:connexion).and_raise(Excon::Error::BadGateway.new('Bad Gateway'))
      end

      it { is_expected.to be_failure }
      its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
    end

    context 'when the environment stores documents in S3' do
      let(:doc_params) do
        {
          filename: 'attestation',
          file_type: 'pdf',
          content: 'much content',
          expires_in: 2.days.to_i
        }
      end
      let(:stored_objects) { [] }
      let(:put_object_response) do
        lambda do |request|
          stored_objects << request.params
          {}
        end
      end

      before do
        stub_credential(:s3_credentials, {
          endpoint: 'https://s3.example.fr',
          region: 'eu-west-2',
          bucket: 'siade-sandbox',
          access_key_id: 'access_key_id',
          secret_access_key: 'secret_access_key'
        })
        Aws.config[:s3] = { stub_responses: { put_object: put_object_response } }
      end

      after { Aws.config.delete(:s3) }

      it { is_expected.to be_success }

      it 'stores the document in the bucket as a PDF' do
        subject

        expect(stored_objects.sole).to include(
          bucket: 'siade-sandbox',
          key: end_with('-attestation.pdf'),
          body: 'much content',
          content_type: 'application/pdf'
        )
      end

      it 'gives a link to the document in the bucket which expires with the document' do
        url = URI(subject.url)

        expect(url.to_s).to start_with('https://s3.example.fr/siade-sandbox/')
        expect(url.path).to end_with('-attestation.pdf')
        expect(Rack::Utils.parse_query(url.query)).to include('X-Amz-Expires' => 2.days.to_i.to_s)
      end

      its(:url_expires_in) { is_expected.to eq(2.days.to_i) }

      context 'when S3 is unavailable' do
        let(:put_object_response) do
          { status_code: 503, headers: {}, body: '<Error><Code>ServiceUnavailable</Code><Message>Please reduce your request rate.</Message></Error>' }
        end

        it { is_expected.to be_failure }
        its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
      end

      context 'when S3 answers a server error without error code' do
        let(:put_object_response) { { status_code: 503, headers: {}, body: '<html>Service Unavailable</html>' } }

        it { is_expected.to be_failure }
        its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
      end

      context 'when S3 times out reading the document' do
        let(:put_object_response) { 'RequestTimeout' }

        it { is_expected.to be_failure }
        its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
      end

      context 'when S3 refuses the credentials' do
        let(:put_object_response) { 'AccessDenied' }

        it 'lets the misconfiguration reach the error tracker' do
          expect { subject }.to raise_error(Aws::S3::Errors::AccessDenied)
        end
      end

      context 'when S3 cannot be reached' do
        let(:put_object_response) { Seahorse::Client::NetworkingError.new(Errno::ECONNREFUSED.new) }

        it { is_expected.to be_failure }
        its(:errors) { is_expected.to include(instance_of(HostingServiceError)) }
      end
    end
  end
end
