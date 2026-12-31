require 'sentry/test_helper'

RSpec.describe 'Report to Sentry of the calls blocked for their IP or a suspended habilitation', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers
  include GeoipDatabaseHelper
  include Sentry::TestHelper

  let!(:initial_sentry_client) { Sentry.get_main_hub.current_client }
  let(:recipient) { '13002526500013' }
  let(:authorization_request) { AuthorizationRequest.create!(siret: recipient, scopes: Scope.all, external_id: '4242') }
  let(:token) { create_token(authorization_request) }
  let(:bearer) { bearer_of(token) }

  before do
    stub_request(:get, %r{/certificats/\d{9}}).to_return(status: 404, body: '')
    use_geoip_test_database
    control_foreign_ips('enforce')
    setup_sentry_test
  end

  after do
    teardown_sentry_test
    Sentry.get_main_hub.bind_client(initial_sentry_client)
    Rack::Attack.reset!
  end

  def create_token(authorization_request, **)
    Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i, **)
  end

  def bearer_of(token)
    TokenFactory.new(Scope.all).valid(uid: token.id)
  end

  def allow_only_ips(allowed_ips, authorization_request: self.authorization_request)
    AuthorizationRequestSecuritySettings.create!(authorization_request:, allowed_ips:)
  end

  def call_api(from:, with: bearer, **params)
    get '/v3/opqibi/unites_legales/329338883/certification_ingenierie',
      params: { recipient:, context: 'test', object: 'test', **params }.compact,
      headers: { 'Authorization' => "Bearer #{with}" },
      env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(from) }

    response
  end

  def sent_reports
    sentry_events.select { |event| event.fingerprint.first == 'blocked-ip' }
  end

  def blocked_call(event)
    event.contexts['Blocked call']
  end

  it 'reports a call from outside the allowed IPs with what identifies the client' do
    allow_only_ips(['192.168.1.0/24'])

    expect(call_api(from: :germany)).to have_http_status(:forbidden)

    report = sent_reports.sole
    expect(report).to have_attributes(level: 'warning', message: 'Call blocked, IP not in the allowed list: DataPass 4242')
    expect(blocked_call(report)).to include(
      reason: 'ip_not_allowed',
      datapass_id: '4242',
      ip: GeoipDatabaseHelper::IPS.fetch(:germany),
      ip_country: 'DE',
      endpoint: 'api_entreprise/v3_and_more/opqibi/certifications_ingenierie#show',
      request_id: be_present
    )
  end

  it 'reports a call from abroad with its country' do
    expect(call_api(from: :germany)).to have_http_status(:forbidden)

    report = sent_reports.sole
    expect(report.message).to eq('Call blocked, IP located abroad: DataPass 4242')
    expect(blocked_call(report)).to include(reason: 'country_not_allowed', ip_country: 'DE')
  end

  it 'never sends the token, wherever the caller puts it' do
    get "/v3/opqibi/unites_legales/329338883/#{bearer}",
      params: { token: bearer },
      headers: { 'Authorization' => "Bearer #{bearer}", 'X-Api-Key' => bearer, 'User-Agent' => bearer },
      env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(:germany) }

    expect(sent_reports.sole.to_h.to_json).not_to include(bearer)
  end

  it 'never sends the identifier of a download link, which gives access to the file' do
    file_id = SecureRandom.uuid

    %w[files inpi/download siaf/fondations/download siaf/associations/download].each do |link|
      Rack::Attack.reset!
      get "/proxy/#{link}/#{file_id}", headers: { 'Authorization' => "Bearer #{bearer}" }, env: { 'REMOTE_ADDR' => GeoipDatabaseHelper::IPS.fetch(:germany) }
    end

    expect(sent_reports.size).to eq(4)
    expect(sent_reports.map(&:to_h).to_json).not_to include(file_id)
  end

  it 'opens one issue per habilitation, whatever the token used' do
    other_client = AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all, external_id: '4343')

    call_api(from: :germany)
    call_api(from: :netherlands, with: bearer_of(create_token(authorization_request)))
    call_api(from: :germany, with: bearer_of(create_token(other_client)))

    fingerprints = sent_reports.map(&:fingerprint)
    expect(fingerprints.size).to eq(3)
    expect(fingerprints.first).to eq(fingerprints.second)
    expect(fingerprints.third).not_to eq(fingerprints.first)
  end

  it 'opens a separate issue per reason' do
    call_api(from: :germany)
    allow_only_ips(['192.168.1.0/24'])
    travel 11.seconds
    call_api(from: :germany)

    expect(sent_reports.map { |report| blocked_call(report)[:reason] }).to eq(%w[country_not_allowed ip_not_allowed])
    expect(sent_reports.map(&:fingerprint).uniq.size).to eq(2)
  end

  it 'reports a client blocked in a loop 10 times per hour and per IP, in a single issue' do
    10.times { call_api(from: :germany) }
    expect(sent_reports.size).to eq(10)

    call_api(from: :germany)
    expect(sent_reports.size).to eq(10)

    call_api(from: :netherlands)
    expect(sent_reports.size).to eq(11)
    expect(sent_reports.map(&:fingerprint).uniq.size).to eq(1)
  end

  it 'reports again a client still blocked once the hour since its first blocked call is over' do
    call_api(from: :germany)

    Rack::Attack.cache.store.redis.with do |redis|
      counter = redis.scan_each(match: "*blocked-ip-report:*:#{authorization_request.id}:*").to_a.sole
      expect(redis.ttl(counter)).to be_between(3_500, 3_600)

      redis.expire(counter, 60)
      10.times { call_api(from: :germany) }
      expect(sent_reports.size).to eq(10)
      expect(redis.ttl(counter)).to be_between(1, 60)

      redis.del(counter)
    end

    call_api(from: :germany)
    expect(sent_reports.size).to eq(11)
  end

  it 'does not report a call that would only be refused, while observing' do
    control_foreign_ips('observe')

    expect(call_api(from: :germany)).to have_http_status(:not_found)
    expect(sent_reports).to be_empty
  end

  it 'does not report blacklisted tokens, whether or not their habilitation is suspended' do
    suspended = AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all, suspended_at: 1.day.ago)

    [authorization_request, suspended].each do |habilitation|
      blacklisted = create_token(habilitation, blacklisted_at: 1.day.ago)

      expect(call_api(from: :france, with: bearer_of(blacklisted))).to have_http_status(:unauthorized)
    end
    expect(sent_reports).to be_empty
  end

  describe 'a suspended habilitation' do
    before { authorization_request.update!(suspended_at: 1.day.ago) }

    it 'is reported as such when it calls, with what identifies the client' do
      expect(call_api(from: :france)).to have_http_status(:forbidden)

      report = sent_reports.sole
      expect(report).to have_attributes(level: 'warning', message: 'Call blocked, habilitation suspended: DataPass 4242')
      expect(blocked_call(report)).to include(
        reason: 'authorization_request_suspended',
        datapass_id: '4242',
        ip: GeoipDatabaseHelper::IPS.fetch(:france),
        ip_country: 'FR',
        endpoint: 'api_entreprise/v3_and_more/opqibi/certifications_ingenierie#show',
        request_id: be_present
      )
    end

    it 'is reported as suspended rather than for its IP when both would block it' do
      allow_only_ips(['192.168.1.0/24'])

      call_api(from: :germany)

      expect(blocked_call(sent_reports.sole)[:reason]).to eq('authorization_request_suspended')
    end

    it 'has an issue of its own, apart from its IP issues and from the other suspended habilitations' do
      other_suspended = AuthorizationRequest.create!(siret: '41816609600069', scopes: Scope.all, external_id: '4343', suspended_at: 1.day.ago)
      call_api(from: :france)
      call_api(from: :france, with: bearer_of(create_token(other_suspended)))
      authorization_request.update!(suspended_at: nil)
      travel 11.seconds
      call_api(from: :germany)

      expect(sent_reports.map { |report| blocked_call(report)[:reason] }).to eq(%w[authorization_request_suspended authorization_request_suspended country_not_allowed])
      expect(sent_reports.map(&:fingerprint).uniq.size).to eq(3)
    end

    it 'is reported 10 times per hour and per IP when it calls in a loop' do
      10.times { call_api(from: :france) }
      expect(sent_reports.size).to eq(10)

      call_api(from: :france)
      expect(sent_reports.size).to eq(10)

      call_api(from: :germany)
      expect(sent_reports.size).to eq(11)
      expect(sent_reports.map(&:fingerprint).uniq.size).to eq(1)
    end

    it 'is named with its DataPass number when a delegated editor calls for it' do
      editor = Editor.create!(name: 'Éditeur', siret: '12345678901234')
      editor_token = EditorToken.create!(editor:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i)
      EditorDelegation.create!(editor:, authorization_request:)

      expect(call_api(from: :france, with: TokenFactory.new([]).editor_valid(uid: editor_token.id))).to have_http_status(:forbidden)

      report = sent_reports.sole
      expect(report.message).to eq('Call blocked, habilitation suspended: DataPass 4242')
      expect(blocked_call(report)).to include(datapass_id: '4242', editor_name: 'Éditeur', editor_siret: '12345678901234')
    end
  end

  it 'does not report calls over their quota' do
    travel_to Time.current.beginning_of_minute
    allow(Rails.logger).to receive(:error).and_call_original
    AuthorizationRequestSecuritySettings.create!(authorization_request:, rate_limit_per_minute: 1)

    call_api(from: :france)

    expect(call_api(from: :france)).to have_http_status(:too_many_requests)
    expect(sent_reports).to be_empty
    expect(Rails.logger).not_to have_received(:error)
  end

  describe 'an editor calling with its own token' do
    let(:editor) { Editor.create!(name: 'Éditeur', siret: '12345678901234', allowed_ips: ['192.168.1.0/24']) }
    let(:editor_token) { EditorToken.create!(editor:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i) }
    let(:editor_bearer) { TokenFactory.new([]).editor_valid(uid: editor_token.id) }

    before { EditorDelegation.create!(editor:, authorization_request:) }

    it 'names the habilitation it acts for and the editor' do
      expect(call_api(from: :germany, with: editor_bearer)).to have_http_status(:forbidden)

      report = sent_reports.sole
      expect(report.message).to eq('Call blocked, IP not in the allowed list: DataPass 4242')
      expect(blocked_call(report)).to include(datapass_id: '4242', editor_name: 'Éditeur', editor_siret: '12345678901234')
    end

    it 'names the editor alone when no habilitation could be resolved' do
      expect(call_api(from: :germany, with: editor_bearer, recipient: nil)).to have_http_status(:forbidden)

      report = sent_reports.sole
      expect(report.message).to eq('Call blocked, IP not in the allowed list: editor Éditeur, no habilitation resolved')
      expect(report.fingerprint).to eq(['blocked-ip', 'ip_not_allowed', "editor:#{editor.id}"])
      expect(blocked_call(report)).not_to have_key(:datapass_id)
    end

    it 'names the habilitation by its id while it has no DataPass number' do
      authorization_request.update!(external_id: nil)

      call_api(from: :germany, with: editor_bearer)

      expect(sent_reports.sole.message).to eq("Call blocked, IP not in the allowed list: habilitation #{authorization_request.id}, no DataPass number")
    end
  end

  describe 'when the report fails' do
    def expect_same_answer_and_security_event
      expect {
        expect(call_api(from: :germany)).to have_attributes(status: 403, body: a_string_including('"code":"00111"'))
      }.to emit_security_event('api.request.blocked').with(
        target: { type: 'token', id: token.id, datapass_id: '4242' },
        details: hash_including(reason: 'country_not_allowed', ip_country: 'DE')
      )
    end

    it 'gives the client the same answer and still tells the CISRT when Sentry raises' do
      allow(Sentry).to receive(:capture_message).and_raise(StandardError)

      expect_same_answer_and_security_event
      expect(Sentry).to have_received(:capture_message)
    end

    it 'gives the client the same answer and still tells the CISRT when Redis raises' do
      allow(Rack::Attack.cache.store).to receive(:increment).and_raise(Redis::CannotConnectError)

      expect_same_answer_and_security_event
      expect(Rack::Attack.cache.store).to have_received(:increment).with(a_string_including('blocked-ip-report'), any_args)
      expect(sent_reports).to be_empty
    end

    it 'gives the client the same answer and still tells the CISRT when Redis is unreachable and the count unknown' do
      allow(Rack::Attack.cache.store).to receive(:increment).and_return(nil)

      expect_same_answer_and_security_event
      expect(Rack::Attack.cache.store).to have_received(:increment).with(a_string_including('blocked-ip-report'), any_args)
      expect(sent_reports).to be_empty
    end
  end
end
