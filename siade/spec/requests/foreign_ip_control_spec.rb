RSpec.describe 'Control of the country of the calling IP', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers
  include GeoipDatabaseHelper

  before do
    stub_request(:get, %r{/certificats/\d{9}}).to_return(status: 404, body: '')
    use_geoip_test_database
    control_foreign_ips('enforce')
  end

  after { Rack::Attack.reset! }

  let(:recipient) { '13002526500013' }
  let(:authorization_request) { AuthorizationRequest.create!(siret: recipient, scopes: Scope.all, external_id: '4242') }
  let(:token) { Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i) }
  let(:bearer) { TokenFactory.new(Scope.all).valid(uid: token.id) }

  def set_up_habilitation(**)
    AuthorizationRequestSecuritySettings.create!(authorization_request:, **)
  end

  def call_api(from:, with: bearer, **params)
    get '/v3/opqibi/unites_legales/329338883/certification_ingenierie',
      params: { recipient:, context: 'test', object: 'test', **params },
      headers: { 'Authorization' => "Bearer #{with}" },
      env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(from) }

    response
  end

  def be_accepted
    have_attributes(status: 404, body: a_string_including('OPQIBI'))
  end

  def be_refused_as_foreign
    have_attributes(status: 403, body: a_string_including('"code":"00111"', 'Adresse IP hors de France'))
  end

  it 'accepts calls from France and from overseas France' do
    expect(call_api(from: :france)).to be_accepted
    expect(call_api(from: :reunion)).to be_accepted
  end

  it 'refuses calls from abroad with an error of its own' do
    expect(call_api(from: :germany)).to be_refused_as_foreign
    expect(call_api(from: :netherlands)).to be_refused_as_foreign
  end

  it 'accepts calls from an IP whose country is unknown' do
    expect(call_api(from: :unknown)).to be_accepted
  end

  it 'accepts calls from abroad once an admin allows them, at most 10 seconds later' do
    settings = set_up_habilitation(allow_foreign_ips: false)
    expect(call_api(from: :germany)).to be_refused_as_foreign

    settings.update!(allow_foreign_ips: true)
    travel 11.seconds

    expect(call_api(from: :germany)).to be_accepted
  end

  it 'leaves the IPs listed on the habilitation by an admin decide alone, wherever they are' do
    set_up_habilitation(allowed_ips: ['203.0.113.128/26'])

    expect(call_api(from: :germany)).to be_accepted
    expect(call_api(from: :france)).to have_attributes(status: 403, body: a_string_including('"code":"00107"'))
  end

  it 'refuses calls from abroad even from an IP listed on the token, a list chosen by whoever creates the token' do
    token.update!(allowed_ips: ['203.0.113.128/26'])

    expect(call_api(from: :germany)).to be_refused_as_foreign
  end

  it 'reports the refusal to the CISRT with its reason and the country' do
    expect { call_api(from: :germany) }.to emit_security_event('api.request.blocked').with(
      target: { type: 'token', id: token.id, datapass_id: '4242' },
      details: hash_including(reason: 'country_not_allowed', rule: 'IP country', ip: '203.0.113.129', ip_country: 'DE')
    )
  end

  it 'does not control a token of the safelist' do
    allow(Rails.configuration).to receive(:jwt_whitelist).and_return([bearer])
    Rack::Attack.instance_variable_set(:@rate_limiting_service, nil)

    expect(call_api(from: :germany)).to be_accepted
  ensure
    Rack::Attack.instance_variable_set(:@rate_limiting_service, nil)
  end

  it 'does not control calls without token, such as the pings of our monitoring' do
    get '/v3/ping', env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(:germany) }

    expect(response).to have_http_status(:ok)
  end

  describe 'an editor calling with its own token' do
    let(:editor) { Editor.create!(name: 'Éditeur', siret: '12345678901234') }
    let(:editor_token) { EditorToken.create!(editor:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i) }
    let(:editor_bearer) { TokenFactory.new([]).editor_valid(uid: editor_token.id) }

    before { EditorDelegation.create!(editor:, authorization_request:) }

    it 'follows the choice made for the habilitation it acts for' do
      other_client = AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all)
      EditorDelegation.create!(editor:, authorization_request: other_client)
      set_up_habilitation(allow_foreign_ips: true)

      expect(call_api(from: :germany, with: editor_bearer)).to be_accepted
      expect(call_api(from: :germany, with: editor_bearer, recipient: other_client.siret)).to be_refused_as_foreign
    end

    it 'leaves the IPs listed on the editor by an admin decide alone, wherever they are' do
      editor.update!(allowed_ips: ['203.0.113.128/26'])

      expect(call_api(from: :germany, with: editor_bearer)).to be_accepted
      expect(call_api(from: :netherlands, with: editor_bearer)).to have_attributes(status: 403, body: a_string_including('"code":"00107"'))
    end

    it 'requires the IP to be listed on the habilitation too when an admin fixed both lists' do
      editor.update!(allowed_ips: ['203.0.113.128/26'])
      set_up_habilitation(allowed_ips: ['203.0.113.0/26'])

      expect(call_api(from: :germany, with: editor_bearer)).to have_attributes(status: 403, body: a_string_including('"code":"00107"'))
    end

    it 'leaves the IPs listed on the editor decide alone for the own token of its client too' do
      editor.update!(allowed_ips: ['203.0.113.128/26'])

      expect(call_api(from: :germany)).to be_accepted
      expect(call_api(from: :netherlands)).to have_attributes(status: 403, body: a_string_including('"code":"00107"'))
    end

    it 'refuses calls from abroad even from an IP listed on the editor token, a list chosen by the editor' do
      editor_token.update!(allowed_ips: ['203.0.113.128/26'])

      expect(call_api(from: :germany, with: editor_bearer)).to be_refused_as_foreign
    end
  end

  describe 'while observing, before calls are refused' do
    before do
      control_foreign_ips('observe')
      allow(LogStasher).to receive(:build_logstash_event).and_call_original
    end

    def expect_logged(**fields)
      expect(LogStasher).to have_received(:build_logstash_event).with(hash_including(**fields), anything)
    end

    it 'accepts the call from abroad and logs that it would be refused' do
      expect(call_api(from: :germany)).to be_accepted
      expect_logged(ip_country: 'DE', ip_country_refused: true)
    end

    it 'logs that a call from abroad would still be accepted for an exempted habilitation' do
      set_up_habilitation(allow_foreign_ips: true)

      call_api(from: :germany)

      expect_logged(ip_country: 'DE', ip_country_refused: false)
    end
  end

  it 'neither locates nor refuses anything when the control is off' do
    control_foreign_ips('off')

    expect(call_api(from: :germany)).to be_accepted
    expect(GeoipDatabase).not_to have_received(:current)
  end

  it 'accepts every call when no geolocation database could be loaded' do
    use_no_geoip_database

    expect(call_api(from: :germany)).to be_accepted
  end

  describe 'when siade is deployed before the site migration adds the exemption' do
    let(:connection) { ActiveRecord::Base.connection }

    before do
      set_up_habilitation(rate_limit_per_minute: 100)
      connection.remove_column(:authorization_request_security_settings, :allow_foreign_ips)
      AuthorizationRequestSecuritySettings.reset_column_information
    end

    after do
      connection.add_column(:authorization_request_security_settings, :allow_foreign_ips, :boolean, default: false, null: false, if_not_exists: true)
      AuthorizationRequestSecuritySettings.reset_column_information
    end

    it 'accepts the calls from abroad of a habilitation no admin could exempt yet' do
      expect(call_api(from: :germany)).to be_accepted
    end
  end

  describe 'on API Particulier v2', api: :particulier do
    it 'refuses the call in the flat error format of this version' do
      get '/api/v2/composition-familiale-v2', headers: { 'X-Api-Key' => bearer }, env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(:germany) }

      expect(response).to have_http_status(:forbidden)
      expect(response_json[:errors]).to contain_exactly(a_string_including('localisée hors de France'))
    end
  end
end
