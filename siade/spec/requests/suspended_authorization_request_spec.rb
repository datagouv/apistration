RSpec.describe 'Suspended authorization request', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers

  before { stub_request(:get, %r{/certificats/\d{9}}).to_return(status: 404, body: '') }

  after { Rack::Attack.reset! }

  let(:recipient) { '13002526500013' }
  let(:authorization_request) { AuthorizationRequest.create!(siret: recipient, scopes: Scope.all, external_id: '4242') }
  let(:token) { create_token }
  let(:bearer) { TokenFactory.new(Scope.all).valid(uid: token.id) }
  let(:editor) { Editor.create!(name: 'Éditeur', siret: '12345678901234') }
  let(:editor_token) { EditorToken.create!(editor:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i) }
  let(:editor_bearer) { TokenFactory.new([]).editor_valid(uid: editor_token.id) }

  def create_token
    Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i)
  end

  def suspend(suspended_authorization_request = authorization_request)
    suspended_authorization_request.update!(suspended_at: Time.zone.now)
  end

  def reactivate
    authorization_request.update!(suspended_at: nil)
  end

  def call_api(with: bearer, **params)
    get '/v3/opqibi/unites_legales/329338883/certification_ingenierie',
      params: { recipient:, context: 'test', object: 'test', **params },
      headers: { 'Authorization' => "Bearer #{with}" }

    response
  end

  def be_accepted
    have_attributes(status: 404, body: a_string_including('OPQIBI'))
  end

  def expect_suspended
    expect(response).to have_http_status(:forbidden)
    expect(response_json.dig(:errors, 0)).to include(code: '00110', title: 'Habilitation suspendue')
  end

  it 'refuses a call made with a token of the habilitation, with an error of its own' do
    suspend

    call_api

    expect_suspended
  end

  it 'refuses a token already in use at most 10 seconds after the suspension' do
    expect(call_api).to be_accepted

    suspend
    travel 11.seconds
    call_api

    expect_suspended
  end

  it 'accepts the calls again at most 10 seconds after the reactivation, except with a token banned meanwhile' do
    kept_bearer = TokenFactory.new(Scope.all).valid(uid: create_token.id)
    suspend
    [bearer, kept_bearer].each { |credential| expect(call_api(with: credential)).to have_http_status(:forbidden) }

    token.update!(blacklisted_at: 1.second.ago)
    reactivate
    travel 11.seconds

    expect(call_api(with: kept_bearer)).to be_accepted
    expect(call_api(with: bearer)).to have_http_status(:unauthorized)
  end

  it 'reports the refusal to the CISRT with its own reason' do
    suspend

    expect { call_api }.to emit_security_event('api.request.blocked').with(
      target: { type: 'token', id: token.id, datapass_id: '4242' },
      details: hash_including(reason: 'authorization_request_suspended', rule: 'Suspended authorization request', datapass_id: '4242')
    )
  end

  it 'refuses even a token of the safelist, which skips every other block' do
    allow(Rails.configuration).to receive(:jwt_whitelist).and_return([bearer])
    Rack::Attack.instance_variable_set(:@rate_limiting_service, nil)
    suspend

    call_api

    expect_suspended
  ensure
    Rack::Attack.instance_variable_set(:@rate_limiting_service, nil)
  end

  describe 'an editor acting for the habilitation with its own token' do
    let!(:delegation) { EditorDelegation.create!(editor:, authorization_request:) }

    it 'is refused, whether or not it names the delegation' do
      suspend

      call_api(with: editor_bearer)
      expect_suspended

      call_api(with: editor_bearer, delegation_id: delegation.id)
      expect_suspended
    end

    it 'still calls for its other clients' do
      other_client = AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all)
      EditorDelegation.create!(editor:, authorization_request: other_client)
      suspend

      expect(call_api(with: editor_bearer, recipient: other_client.siret)).to be_accepted
    end
  end

  describe 'a download link delivered before the suspension' do
    let!(:inpi_request) { stub_request(:any, /inpi/) }

    def link(credential, type)
      params = { target: 'actes', document_id: valid_rne_document_id, timestamp: Time.zone.now.to_i, token_id: credential.id, token_type: type, authorization_request_id: authorization_request.id }

      "/proxy/inpi/download/#{StringEncryptorService.instance.encrypt_url_safe(params.compact.to_json)}"
    end

    it 'no longer downloads the document for a token of the habilitation' do
      delivered_link = link(token, 'classic')
      suspend

      get delivered_link

      expect_suspended
      expect(inpi_request).not_to have_been_requested
    end

    it 'no longer downloads it when the link predates the habilitation being written in links' do
      params = { target: 'actes', document_id: valid_rne_document_id, timestamp: Time.zone.now.to_i, token_id: token.id }
      delivered_link = "/proxy/inpi/download/#{StringEncryptorService.instance.encrypt_url_safe(params.to_json)}"
      suspend

      get delivered_link

      expect_suspended
      expect(inpi_request).not_to have_been_requested
    end

    it 'no longer downloads it for a delegated editor' do
      EditorDelegation.create!(editor:, authorization_request:)
      delivered_link = link(editor_token, 'editor')
      suspend

      get delivered_link

      expect_suspended
      expect(inpi_request).not_to have_been_requested
    end
  end

  describe 'when siade is deployed before the site migration adds the suspension' do
    let(:connection) { ActiveRecord::Base.connection }

    before do
      token
      connection.remove_column(:authorization_requests, :suspended_at)
      AuthorizationRequest.reset_column_information
    end

    after do
      connection.add_column(:authorization_requests, :suspended_at, :datetime, if_not_exists: true)
      AuthorizationRequest.reset_column_information
    end

    it 'accepts the calls, then refuses them once suspended without waiting for a restart' do
      expect(call_api).to be_accepted

      connection.add_column(:authorization_requests, :suspended_at, :datetime)
      connection.execute("UPDATE authorization_requests SET suspended_at = now() WHERE id = '#{authorization_request.id}'")
      travel 11.seconds
      call_api

      expect_suspended
    end
  end

  describe 'on API Particulier v2', api: :particulier do
    let(:authorization_request) { AuthorizationRequest.create!(scopes: Scope.all) }

    it 'refuses the call in the flat error format of this version' do
      suspend

      get '/api/v2/composition-familiale-v2', headers: { 'X-Api-Key' => bearer }

      expect(response).to have_http_status(:forbidden)
      expect(response_json[:errors]).to contain_exactly(a_string_including('temporairement suspendue'))
    end
  end
end
