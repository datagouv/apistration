RSpec.describe 'IPs of an editor applied to the own tokens of its delegated clients', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers

  before { stub_request(:get, %r{/certificats/\d{9}}).to_return(status: 404, body: '') }

  after { Rack::Attack.reset! }

  let(:editor_ip) { '192.0.2.10' }
  let(:client_ip) { '198.51.100.20' }
  let(:unknown_ip) { '203.0.113.30' }

  let(:editor) { create_editor(allowed_ips: ['192.0.2.0/24']) }
  let(:authorization_request) { AuthorizationRequest.create!(siret: '13002526500013', scopes: Scope.all, external_id: '4242') }
  let(:token) { Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i) }
  let(:bearer) { TokenFactory.new(Scope.all).valid(uid: token.id) }

  def create_editor(allowed_ips:)
    Editor.create!(name: 'Éditeur', siret: '12345678901234', allowed_ips:)
  end

  def delegate_to(editor, **)
    EditorDelegation.create!(editor:, authorization_request:, **)
  end

  def list_on_habilitation(*allowed_ips)
    AuthorizationRequestSecuritySettings.create!(authorization_request:, allowed_ips:)
  end

  def call_api(from:)
    get '/v3/opqibi/unites_legales/329338883/certification_ingenierie',
      params: { recipient: authorization_request.siret, context: 'test', object: 'test' },
      headers: { 'Authorization' => "Bearer #{bearer}" },
      env: { 'REMOTE_ADDR' => from }

    response
  end

  def be_accepted
    have_attributes(status: 404, body: a_string_including('OPQIBI'))
  end

  def be_refused_for_its_ip
    have_attributes(status: 403, body: a_string_including('"code":"00107"'))
  end

  it 'accepts a delegated client from the IPs of its editor only' do
    delegate_to(editor)

    expect(call_api(from: editor_ip)).to be_accepted
    expect(call_api(from: unknown_ip)).to be_refused_for_its_ip
  end

  it 'reports the refusal to the CISRT as an IP not allowed' do
    delegate_to(editor)

    expect { call_api(from: unknown_ip) }.to emit_security_event('api.request.blocked').with(
      target: { type: 'token', id: token.id, datapass_id: '4242' },
      details: hash_including(reason: 'ip_not_allowed', rule: 'IP whitelist', ip: unknown_ip)
    )
  end

  it 'follows the list of the habilitation alone when it has one, so that a client calling from its own server is not cut' do
    delegate_to(editor)
    list_on_habilitation('198.51.100.0/24')

    expect(call_api(from: client_ip)).to be_accepted
    expect(call_api(from: editor_ip)).to be_refused_for_its_ip
  end

  it 'applies the IPs of the editor when the habilitation has settings but no IP' do
    delegate_to(editor)
    list_on_habilitation

    expect(call_api(from: editor_ip)).to be_accepted
    expect(call_api(from: unknown_ip)).to be_refused_for_its_ip
  end

  it 'still narrows the IPs of the editor to those of the token' do
    delegate_to(editor)
    token.update!(allowed_ips: ['192.0.2.10/32'])

    expect(call_api(from: editor_ip)).to be_accepted
    expect(call_api(from: '192.0.2.11')).to be_refused_for_its_ip
  end

  it 'refuses an IP listed on the token but not on the editor, a list chosen by whoever creates the token' do
    delegate_to(editor)
    token.update!(allowed_ips: ['198.51.100.20/32'])

    expect(call_api(from: client_ip)).to be_refused_for_its_ip
  end

  it 'accepts any IP when the editor has no list' do
    delegate_to(create_editor(allowed_ips: []))

    expect(call_api(from: unknown_ip)).to be_accepted
  end

  it 'accepts any IP when the delegation is revoked' do
    delegate_to(editor, revoked_at: 1.day.ago)

    expect(call_api(from: unknown_ip)).to be_accepted
  end

  it 'accepts any IP for a habilitation without delegation, whatever the lists of the editors of others' do
    EditorDelegation.create!(editor:, authorization_request: AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all))

    expect(call_api(from: unknown_ip)).to be_accepted
  end

  describe 'a habilitation delegated to several editors' do
    before { delegate_to(editor) }

    it 'accepts the IPs of each of them' do
      delegate_to(create_editor(allowed_ips: ['198.51.100.0/24']))

      expect(call_api(from: editor_ip)).to be_accepted
      expect(call_api(from: client_ip)).to be_accepted
      expect(call_api(from: unknown_ip)).to be_refused_for_its_ip
    end

    it 'keeps filtering on the known IPs when one of them has no list' do
      delegate_to(create_editor(allowed_ips: []))

      expect(call_api(from: editor_ip)).to be_accepted
      expect(call_api(from: unknown_ip)).to be_refused_for_its_ip
    end
  end

  describe 'a change made after the token is known' do
    it 'applies the new IPs of the editor at most 10 seconds later' do
      delegate_to(editor)
      expect(call_api(from: client_ip)).to be_refused_for_its_ip

      editor.update!(allowed_ips: ['198.51.100.0/24'])
      travel 11.seconds

      expect(call_api(from: client_ip)).to be_accepted
      expect(call_api(from: editor_ip)).to be_refused_for_its_ip
    end

    it 'stops filtering at most 10 seconds after the delegation is revoked' do
      delegation = delegate_to(editor)
      expect(call_api(from: unknown_ip)).to be_refused_for_its_ip

      delegation.update!(revoked_at: Time.current)
      travel 11.seconds

      expect(call_api(from: unknown_ip)).to be_accepted
    end

    it 'keeps the last known IPs of the editor while the database is unavailable' do
      delegate_to(editor)
      expect(call_api(from: editor_ip)).to be_accepted

      allow(Token).to receive(:find).and_raise(ActiveRecord::ConnectionNotEstablished)
      travel 11.seconds

      expect(call_api(from: editor_ip)).to be_accepted
      expect(call_api(from: unknown_ip)).to be_refused_for_its_ip
    end
  end
end
