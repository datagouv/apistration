RSpec.describe MonitoringService, type: :service do
  let(:instance) { described_class.instance }
  let(:provider) { 'dummy' }

  before do
    instance.set_provider(provider)
  end

  after do
    Sentry.get_current_scope.clear
  end

  describe 'tracking methods' do
    describe '#track_provider_error' do
      subject { instance.track_provider_error(error) }

      let(:error) { ProviderInternalServerError.new('INSEE', 'PANIK') }
      let(:monitoring_private_context) do
        {
          oauth_token: 'very_secret'
        }
      end

      before do
        error.add_to_monitoring_private_context(monitoring_private_context)
      end

      it 'sets extra context with error payload, which returns json api error with all available informations' do
        expect(Sentry).to receive(:set_context).with(
          'Provider error',
          hash_including(
            error.to_h
          )
        )

        subject
      end

      it 'sets extra context with monitoring private context, which is not returned to users' do
        expect(Sentry).to receive(:set_context).with(
          'Provider error',
          hash_including(
            monitoring_private_context
          )
        )

        subject
      end

      it 'tracks event as warning, with provider name and error kind' do
        expect(Sentry).to receive(:capture_message).with(
          /#{error.provider_name}.*#{error.detail}/,
          hash_including(
            level: 'warning'
          )
        )

        subject
      end

      it 'tracks event with fingerprint grouped by provider error code' do
        expect(Sentry).to receive(:capture_message).with(
          /#{error.provider_name}.*#{error.detail}/,
          hash_including(
            fingerprint: ['provider-error', error.code]
          )
        )

        subject
      end
    end

    describe '#track_deprecated_data' do
      subject { instance.track_deprecated_data(field, deprecated_data) }

      let(:field) { 'category_juridique' }
      let(:deprecated_data) { '7510' }

      it 'tracks event as info, with provider name and field missing' do
        expect(Sentry).to receive(:capture_message).with(
          /#{provider}.*#{field}.*#{deprecated_data}/,
          hash_including(
            level: 'info'
          )
        )

        subject
      end
    end

    describe '#track_with_added_context' do
      subject { instance.track_with_added_context(level, message, extra_context) }

      let(:level) { 'info' }
      let(:message) { 'whatever' }
      let(:extra_context) { { foo: 'bar' } }

      it 'sets extra context' do
        expect(Sentry).to receive(:set_context).with(
          'Extra context',
          hash_including(
            extra_context
          )
        )

        subject
      end

      it 'tracks event with level and message' do
        expect(Sentry).to receive(:capture_message).with(
          message,
          {
            level:
          }
        )

        subject
      end

      context 'with a fingerprint' do
        subject { instance.track_with_added_context(level, message, extra_context, fingerprint: %w[foo bar]) }

        it 'forwards it to Sentry' do
          expect(Sentry).to receive(:capture_message).with(
            message,
            {
              level:,
              fingerprint: %w[foo bar]
            }
          )

          subject
        end
      end
    end

    describe '#set_retriever_context' do
      subject { instance.set_retriever_context(retriever_context) }

      let(:retriever_context) { Interactor::Context.new(context_data) }
      let(:context_data) { { operation_id: 'api_particulier_v3_dummy', params: { nomNaissance: 'DUPONT' }, json_body: { nom: 'DUPONT' } } }

      it 'sends only the keys known to hold no personal data' do
        expect(Sentry).to receive(:set_context).with(
          'Retriever',
          { operation_id: 'api_particulier_v3_dummy', error_codes: [] }
        )

        subject
      end
    end

    describe '#track' do
      subject { instance.track(level, message) }

      let(:level) { 'warning' }
      let(:message) { 'Oops' }

      it 'tracks event with level and message' do
        expect(Sentry).to receive(:capture_message).with(
          message,
          {
            level:
          }
        )

        subject
      end

      it 'logs through rails logger with valid level' do
        expect(Rails.logger).to receive(:warn).with(message)

        subject
      end
    end
  end

  describe 'context setup methods' do
    describe '#set_user_context' do
      subject { instance.set_user_context(user_context) }

      let(:user_uuid) { SecureRandom.uuid }
      let(:jti_uuid) { SecureRandom.uuid }

      let(:user_context) do
        {
          id: user_uuid,
          scopes: %w[scope1 scope2],
          jti: jti_uuid
        }
      end

      it 'sets user context for Sentry' do
        expect(Sentry).to receive(:set_user).with(
          user_context
        )

        subject
      end
    end

    describe '#set_provider' do
      subject { instance.set_provider(provider) }

      let(:provider) { 'dummy' }

      it 'calls Sentry.set_tags with correct attributes' do
        expect(Sentry).to receive(:set_tags).with(
          provider:
        )

        subject
      end
    end

    describe '#set_controller_params' do
      subject { instance.set_controller_params(params) }

      let(:params) do
        {
          'action' => 'show',
          'controller' => 'api/v2/dummy_controller',
          'siren' => valid_siren,
          'token' => 'secret',
          'numeroFiscal' => '1234567890123',
          'identite' => {
            'nomNaissance' => 'Dupont',
            'prenoms' => %w[Jean Pierre],
            'dateDeNaissance' => '1980-01-01'
          }
        }
      end

      it 'calls set_context with sensitive params filtered, nested ones included' do
        expect(Sentry).to receive(:set_context).with(
          'Controller params',
          {
            params: {
              'action' => 'show',
              'controller' => 'api/v2/dummy_controller',
              'siren' => valid_siren,
              'token' => '[FILTERED]',
              'numeroFiscal' => '[FILTERED]',
              'identite' => {
                'nomNaissance' => '[FILTERED]',
                'prenoms' => '[FILTERED]',
                'dateDeNaissance' => '[FILTERED]'
              }
            }
          }
        )

        subject
      end

      context 'with every civility param of API Particulier v2 and v3' do
        let(:params) do
          {
            'controller' => 'api_particulier/v3_and_more/dummy',
            'action' => 'show',
            'recipient' => '13002526500013',
            'nomUsage' => 'MARTIN',
            'nomNaissance' => 'DUPONT',
            'prenoms' => %w[JEAN],
            'anneeDateNaissance' => '1980',
            'moisDateNaissance' => '01',
            'jourDateNaissance' => '01',
            'dateNaissance' => '1980-01-01',
            'sexeEtatCivil' => 'M',
            'sexe' => 'M',
            'nomCommuneNaissance' => 'PARIS',
            'codeCogInseeCommuneNaissance' => '75056',
            'codeCogInseePaysNaissance' => '99100',
            'codeCogInseeDepartementNaissance' => '75',
            'immatriculation' => 'AA-123-AA'
          }
        end

        it 'sends none of them in clear, but keeps the recipient' do
          allow(Sentry).to receive(:set_context)

          subject

          expect(Sentry).to have_received(:set_context) do |_title, context|
            expect(context[:params].except('controller', 'action', 'recipient').values).to all(eq('[FILTERED]'))
            expect(context[:params]['recipient']).to eq('13002526500013')
          end
        end
      end

      it 'tags context with controller and action' do
        expect(instance).to receive(:set_tags).with(
          endpoint: "#{params['controller']}##{params['action']}"
        )

        subject
      end
    end

    describe '#set_context' do
      subject { instance.set_context(title, context) }

      let(:title) { 'Provider error' }

      context 'when context contains http_response_body with personal data' do
        let(:body) { '{"nom": "Dupont", "prenom": "Jean", "dateNaissance": "1990-01-01"}' }
        let(:context) { { http_response_body: body, status: 200 } }

        it 'encrypts the body before sending to Sentry' do
          encrypted = 'encrypted_data'
          data_encryptor = instance_double(DataEncryptor, encrypt: encrypted)
          allow(DataEncryptor).to receive(:new).with(body).and_return(data_encryptor)

          expect(Sentry).to receive(:set_context).with(
            title,
            { http_response_body: encrypted, status: 200 }
          )

          subject
        end
      end

      context 'when context contains a GIP-MDS DADe identity, certified by the SNGI' do
        let(:body) { '{"individu": {"nomFamilleSngi": "DUPONT", "prenomsSngi": "JEAN", "dateNaissanceSngi": "01011990"}}' }
        let(:context) { { http_response_body: body, status: 200 } }

        it 'encrypts the body before sending to Sentry' do
          data_encryptor = instance_double(DataEncryptor, encrypt: 'encrypted_data')
          allow(DataEncryptor).to receive(:new).with(body).and_return(data_encryptor)

          expect(Sentry).to receive(:set_context).with(title, { http_response_body: 'encrypted_data', status: 200 })

          subject
        end
      end

      context 'when context contains body key with personal data' do
        let(:body) { '{"nom": "Dupont", "prenom": "Jean"}' }
        let(:context) { { body:, status: 200 } }

        it 'encrypts the body before sending to Sentry' do
          encrypted = 'encrypted_data'
          data_encryptor = instance_double(DataEncryptor, encrypt: encrypted)
          allow(DataEncryptor).to receive(:new).with(body).and_return(data_encryptor)

          expect(Sentry).to receive(:set_context).with(
            title,
            { body: encrypted, status: 200 }
          )

          subject
        end
      end

      context 'when context contains a body tagged UTF-8 with invalid bytes' do
        let(:body) { "{\"error\": \"donn\xE9es\"}".dup.force_encoding(Encoding::UTF_8) }
        let(:context) { { http_response_body: body, status: 500 } }

        it 'still sends the context to Sentry instead of raising' do
          expect(Sentry).to receive(:set_context).with(title, context)

          subject
        end
      end

      context 'when context contains body without personal data' do
        let(:context) { { http_response_body: '{"error": "not_found"}', status: 404 } }

        it 'sends context as-is to Sentry' do
          expect(Sentry).to receive(:set_context).with(title, context)

          subject
        end
      end

      context 'when context has only one personal data key (below threshold)' do
        let(:context) { { http_response_body: '{"nom": "Dupont", "code": "123"}', status: 200 } }

        it 'does not encrypt' do
          expect(Sentry).to receive(:set_context).with(title, context)

          subject
        end
      end

      context 'when context has no body key' do
        let(:context) { { status: 200, message: 'ok' } }

        it 'sends context as-is to Sentry' do
          expect(Sentry).to receive(:set_context).with(title, context)

          subject
        end
      end

      context 'when encryption fails with GPGME::Error' do
        let(:body) { '{"nom": "Dupont", "prenom": "Jean"}' }
        let(:context) { { http_response_body: body, status: 200 } }

        before do
          allow(DataEncryptor).to receive(:new).and_raise(GPGME::Error.new(0))
        end

        it 'replaces body with failure message' do
          expect(Sentry).to receive(:set_context).with(
            title,
            { http_response_body: described_class::ENCRYPTION_FAILED_PLACEHOLDER, status: 200 }
          )

          subject
        end
      end
    end
  end
end
