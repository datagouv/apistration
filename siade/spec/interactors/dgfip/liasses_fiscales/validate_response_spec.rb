RSpec.describe DGFIP::LiassesFiscales::ValidateResponse, type: :validate_response do
  describe '.call' do
    subject { described_class.call(response:) }

    let(:response) { instance_double(Net::HTTPOK, code:, body:) }

    context 'when status is 200' do
      let(:code) { 200 }

      context 'when body is a valid json' do
        context 'with declarations' do
          let(:body) do
            { declarations: ['anything'] }.to_json
          end

          it { is_expected.to be_a_success }

          its(:errors) { is_expected.to be_empty }

          its(:cacheable) { is_expected.to be(true) }
        end

        context 'without declarations' do
          let(:body) do
            { declarations: [] }.to_json
          end

          it { is_expected.to be_a_failure }

          its(:errors) { is_expected.to include(instance_of(NotFoundError)) }

          its(:cacheable) { is_expected.to be(false) }
        end
      end

      context 'when body is an HTML error page' do
        let(:body) { read_payload_file('dgfip/liasses_fiscales/server_error.html') }

        it { is_expected.to be_a_failure }

        its(:errors) { is_expected.to include(instance_of(ProviderInternalServerError)) }

        its(:cacheable) { is_expected.to be(false) }
      end

      context 'when body is not a valid json' do
        let(:body) { 'whatever' }

        it { is_expected.to be_a_failure }

        its(:errors) { is_expected.to include(instance_of(ProviderUnknownError)) }

        its(:cacheable) { is_expected.to be(false) }
      end
    end

    context 'when http status is a 404' do
      let(:code) { 404 }
      let(:body) { '{}' }

      it { is_expected.to be_a_failure }

      its(:errors) { is_expected.to include(instance_of(NotFoundError)) }

      its(:cacheable) { is_expected.to be(false) }
    end

    context 'when http status is a 503' do
      let(:code) { 503 }
      let(:body) { '' }

      it { is_expected.to be_a_failure }

      its(:errors) { is_expected.to include(instance_of(ProviderUnavailable)) }

      its(:cacheable) { is_expected.to be(false) }
    end

    context 'when DGFIP fails with a runtime error described in JSON' do
      let(:code) { 500 }
      let(:body) { { erreur: { code: 303_001, message: 'Runtime Error' } }.to_json }

      it { is_expected.to be_a_failure }

      its(:errors) { is_expected.to contain_exactly(instance_of(ProviderTemporaryError)) }

      its(:cacheable) { is_expected.to be(false) }
    end

    context 'when DGFIP fails with a JSON body which does not hold an error code' do
      let(:code) { 500 }
      let(:body) { { erreur: 'Service indisponible' }.to_json }

      it { is_expected.to be_a_failure }

      its(:errors) { is_expected.to contain_exactly(instance_of(ProviderUnknownError)) }

      its(:cacheable) { is_expected.to be(false) }
    end

    [401, 429].each do |refused_status|
      context "when DGFIP refuses the call with a #{refused_status} described in JSON" do
        let(:code) { refused_status }
        let(:body) { { erreur: { message: 'whatever' } }.to_json }

        it { is_expected.to be_a_failure }

        its(:errors) { is_expected.to contain_exactly(instance_of(ProviderUnknownError)) }

        its(:cacheable) { is_expected.to be(false) }
      end
    end

    context 'when http status is another error' do
      let(:code) { 403 }
      let(:body) { '' }

      it { is_expected.to be_a_failure }

      its(:errors) { is_expected.to include(instance_of(ProviderUnknownError)) }

      its(:cacheable) { is_expected.to be(false) }
    end
  end
end
