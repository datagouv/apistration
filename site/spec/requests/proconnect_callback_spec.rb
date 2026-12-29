require 'rails_helper'

RSpec.describe 'GET /auth/proconnect_api_entreprise/callback' do
  subject(:callback) do
    post '/auth/proconnect_api_entreprise'
    state = Rack::Utils.parse_query(URI(response.location.to_s).query)['state']

    get '/auth/proconnect_api_entreprise/callback', params: { code: 'authorization-code', state: }, env: { 'REMOTE_ADDR' => '203.0.113.4' }
  end

  let(:user) { create(:user) }
  let(:userinfo) do
    JSON::JWT.new(
      sub: user.oauth_api_gouv_id,
      email: user.email,
      given_name: user.first_name,
      usual_name: user.last_name,
      idp_id: 'idp-uuid'
    ).to_s
  end
  let(:logstash_output) { StringIO.new }
  let(:login_attempt_line) do
    logstash_output.string.lines.map { |line| JSON.parse(line) }.find { |line| line['security_events']&.sole&.dig('event') == 'auth.login.attempted' }
  end

  before do
    host! 'entreprise.api.localtest.me'
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))

    stub_request(:get, %r{/.well-known/openid-configuration}).and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: {
        authorization_endpoint: 'https://proconnect.test/authorize',
        token_endpoint: 'https://proconnect.test/token',
        userinfo_endpoint: 'https://proconnect.test/userinfo'
      }.to_json
    )
    stub_request(:post, 'https://proconnect.test/token').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: { access_token: 'access-token', id_token: JSON::JWT.new(acr:).to_s }.to_json
    )
    stub_request(:get, 'https://proconnect.test/userinfo').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/jwt' },
      body: userinfo
    )
  end

  context 'when ProConnect performed MFA' do
    let(:acr) { 'eidas1-mfa' }

    it 'signs the user in' do
      callback

      expect(response).to redirect_to(authorization_requests_url)
    end

    it 'logs the login attempt on its own logstash line, with the IP of the callback' do
      callback

      expect(login_attempt_line).to include(
        'ip' => '203.0.113.4',
        'security_events' => [
          {
            'event' => 'auth.login.attempted',
            'actor' => { 'email' => user.email, 'role' => 'user' },
            'target' => { 'type' => 'user', 'id' => user.id, 'email' => user.email },
            'details' => { 'outcome' => 'success', 'method' => 'proconnect', 'idp' => 'idp-uuid', 'mfa' => true, 'acr' => 'eidas1-mfa' }
          }
        ]
      )
    end
  end

  context 'when ProConnect did not perform MFA' do
    let(:acr) { 'eidas1' }

    it 'redirects to the login page' do
      callback

      expect(response).to redirect_to(login_url)
    end

    it 'logs the denied login attempt on its own logstash line' do
      callback

      expect(login_attempt_line['security_events'].sole).to include(
        'event' => 'auth.login.attempted',
        'details' => hash_including('outcome' => 'denied', 'reason' => 'mfa_missing', 'acr' => 'eidas1', 'idp' => 'idp-uuid')
      )
    end
  end

  context 'when ProConnect sends the user back with an error instead of a code' do
    subject(:refused_callback) do
      post "/auth/proconnect_api_#{type}"
      state = Rack::Utils.parse_query(URI(response.location.to_s).query)['state']

      get "/auth/proconnect_api_#{type}/callback", params: { error:, error_description:, state: }
      follow_redirect!
      follow_redirect!
    end

    let(:type) { 'entreprise' }
    let(:acr) { nil }

    before do
      stub_request(:post, 'https://proconnect.test/token').and_return(status: 400)
    end

    {
      'ProConnect Identité refuses the login, relayed as a technical error' =>
        ['invalid_request', 'authentication aborted due to a technical error on the authorization server'],
      'the federation cannot reach the required acr' =>
        ['access_denied', 'requested ACRs could not be satisfied']
    }.each do |reason, (error_code, description)|
      context "when #{reason}" do
        let(:error) { error_code }
        let(:error_description) { description }

        %w[entreprise particulier].each do |api|
          context "when on API #{api.capitalize}" do
            let(:type) { api }

            before { host! "#{api}.api.localtest.me" }

            it 'tells the user on the login page what ProConnect must verify and whom to contact' do
              refused_callback

              expect(request.path).to eq(login_path)
              expect(response.body).to include('FranceConnect si elle vous est demandée', "support@#{api}.api.gouv.fr")
            end
          end
        end
      end
    end

    context 'when ProConnect is failing' do
      let(:error) { 'server_error' }
      let(:error_description) { "something\nbad happened" }

      it 'shows the unknown error message without exchanging a missing code' do
        refused_callback

        expect(response.body).to include('Une erreur inconnue est survenue')
        expect(WebMock).not_to have_requested(:post, 'https://proconnect.test/token')
      end

      it 'alerts us with the error, on a single line' do
        allow(MonitoringService.instance).to receive(:track)

        refused_callback

        expect(MonitoringService.instance).to have_received(:track).with(
          'OAuth security: ProConnect returned an error',
          level: 'warning',
          context: { provider: :proconnect_api_entreprise, error: '["server_error", "something\\nbad happened"]' }
        )
      end
    end
  end
end
