RSpec.describe 'Duplicate calls protection' do
  let(:recipient) { valid_siret(:recipient) }

  describe 'with FranceConnect' do
    let(:scopes) { %w[cnaf_quotient_familial cnaf_allocataires cnaf_enfants cnaf_adresse] }
    let(:users_scopes) { { 'first_user' => scopes, 'second_user' => scopes } }
    let(:provider_response) do
      {
        status: 200,
        body: read_payload_file('cnav/quotient_familial_v2/make_request_valid.json'),
        headers: { 'X-APISECU-FD' => '00810011' }
      }
    end
    let(:calls_during_first_one) { [] }
    let(:concurrent_statuses) { [] }

    before do
      host! 'particulier.api.localtest.me'

      stub_cnav_authenticate('quotient_familial_v2')
      stub_france_connect_users
      stub_provider
    end

    def stub_france_connect_users
      stub_france_connect_jwks

      stub_request(:post, Siade.credentials[:france_connect_v2_check_token_url]).to_return do |request|
        token = URI.decode_www_form(request.body).to_h['token']

        { status: 200, body: encrypt_payload(france_connect_payload_for(token.delete_suffix('_other_token'))) }
      end
    end

    def france_connect_payload_for(user)
      france_connect_decrypted_payload(scopes: users_scopes.fetch(user).join(' ')).tap do |payload|
        payload[:token_introspection].merge!(sub: user, family_name: user.tr('_', '-').upcase)
      end
    end

    def stub_provider
      stub_request(:get, cnav_url('quotient_familial_v2')).with(query: hash_including({})).to_return do
        while (token = calls_during_first_one.shift)
          session = open_session
          session.host! 'particulier.api.localtest.me'
          call_with(token, session)
          concurrent_statuses << session.response.status
        end

        provider_response
      end
    end

    def call_with(token, session = self)
      session.get '/v3/dss/quotient_familial/france_connect', params: { recipient: }, headers: { 'Authorization' => "Bearer #{token}" }
    end

    it 'serves a user while the same call is running for another user' do
      calls_during_first_one << 'second_user'

      call_with('first_user')

      expect(concurrent_statuses).to eq([200])
      expect(response).to have_http_status(:ok)
    end

    it 'refuses every simultaneous call of the same user until the first one ends, whatever the access token' do
      calls_during_first_one.push('first_user', 'first_user_other_token')

      call_with('first_user')

      expect(concurrent_statuses).to eq([409, 409])
      expect(response).to have_http_status(:ok)
    end

    it 'does not write the user identifier in the cache keys' do
      keys = []
      allow(Rails.cache).to receive(:write).and_wrap_original do |original, key, *args, **options|
        keys << key.to_s
        original.call(key, *args, **options)
      end

      call_with('first_user')

      expect(keys).not_to be_empty
      expect(keys.join).not_to include('first_user')
    end

    context 'when the user did not grant the scopes' do
      let(:users_scopes) { { 'first_user' => %w[openid] } }

      it 'answers the authorization error again on the next call' do
        2.times do
          call_with('first_user')

          expect(response).to have_http_status(:forbidden)
        end
      end
    end

    context 'when the first call crashes' do
      it 'serves the next call of the same user' do
        allow(CNAV::QuotientFamilialV2).to receive(:call).and_raise('unexpected')
        call_with('first_user')
        expect(response).to have_http_status(:internal_server_error)
        allow(CNAV::QuotientFamilialV2).to receive(:call).and_call_original

        call_with('first_user')

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'on API Entreprise' do
    before { host! 'entreprise.api.localtest.me' }

    def call_with(token, session: self, params: {}, headers: {})
      session.get "/v3/insee/sirene/unites_legales/#{valid_siren}",
        params: { recipient:, context: 'context' }.merge(params),
        headers: { 'Authorization' => "Bearer #{token}" }.merge(headers)
    end

    it 'answers the validation error again on the next call when a mandatory parameter is missing' do
      2.times do
        call_with(yes_jwt)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response_json[:errors].pluck(:code)).to eq(['00202'])
      end
    end

    it 'does not call the provider for a refused call, even when its response is asked for' do
      token = back_office_jwt
      refused_calls = []
      provider_calls = 0
      call = lambda do |session|
        call_with(token, session:, params: { object: 'object' }, headers: { ProviderResponseDebuggingService::HEADER_NAME => 'true', 'Cache-Control' => 'no-cache' })
      end

      stub_insee_authenticate
      stub_request(:get, %r{/siren/#{valid_siren}}).to_return do
        provider_calls += 1

        if provider_calls == 1
          open_session do |session|
            session.host! 'entreprise.api.localtest.me'
            call.call(session)
            refused_calls << session.response.status
          end
        end

        { status: 200, body: read_payload_file('insee/entreprise_restored_active_GE.json') }
      end

      call.call(self)

      expect(refused_calls).to eq([409])
      expect(provider_calls).to eq(1)
    end
  end
end
