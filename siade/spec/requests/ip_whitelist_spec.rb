RSpec.describe 'IP Whitelist', api: :entreprise do
  after { Rack::Attack.reset! }

  def extract_without_context_url_for(options)
    url_for(options.merge(_recall: {}))
  end

  let(:authorization_request) { AuthorizationRequest.create!(siret: '12345678901234', scopes: Scope.all, external_id: '4242') }
  let(:token_record) do
    Token.create!(
      iat: 1.day.ago.to_i,
      exp: 1.year.from_now.to_i,
      authorization_request_model_id: authorization_request.id
    )
  end
  let(:jwt) { TokenFactory.new(Scope.all).valid(uid: token_record.id) }
  let(:headers_params) { { 'Authorization' => "Bearer #{jwt}" } }

  let(:endpoint) do
    {
      controller: 'api_entreprise/v3_and_more/opqibi/certifications_ingenierie',
      api_version: 3,
      action: 'show',
      siren: '123456789'
    }
  end
  let(:url) { extract_without_context_url_for(**endpoint, only_path: true) }

  context 'without IP whitelist configured' do
    it 'allows request from any IP' do
      get url, headers: headers_params

      expect(response).not_to have_http_status(:forbidden)
    end

    it 'logs no recipient that is not a SIRET, whatever the caller sends' do
      allow(LogStasher).to receive(:build_logstash_event).and_call_original

      get url, params: { recipient: { token: 'secret' } }, headers: headers_params

      expect(LogStasher).to have_received(:build_logstash_event).with(hash_including(ip_restricted: false), anything)
      expect(LogStasher).not_to have_received(:build_logstash_event).with(hash_including(:recipient), anything)
    end

    it 'logs the call as made with a token without IP restriction' do
      allow(LogStasher).to receive(:build_logstash_event).and_call_original

      get url, headers: headers_params

      expect(LogStasher).to have_received(:build_logstash_event).with(hash_including(ip_restricted: false), anything)
    end
  end

  context 'with IP whitelist configured' do
    before do
      AuthorizationRequestSecuritySettings.create!(
        authorization_request:,
        allowed_ips: ['192.168.1.0/24']
      )
    end

    context 'when request comes from whitelisted IP' do
      it 'allows the request' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => '192.168.1.50' }

        expect(response).not_to have_http_status(:forbidden)
      end

      it 'logs the call as made with an IP restricted token' do
        allow(LogStasher).to receive(:build_logstash_event).and_call_original

        get url, headers: headers_params, env: { 'REMOTE_ADDR' => '192.168.1.50' }

        expect(LogStasher).to have_received(:build_logstash_event).with(hash_including(ip_restricted: true), anything)
      end
    end

    context 'when request comes from non-whitelisted IP' do
      let(:non_whitelisted_ip) { '8.8.8.8' }

      it 'returns 403' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip }

        expect(response).to have_http_status(:forbidden)
      end

      it 'emits a request blocked outside the allowed IPs, naming the token and its DataPass id' do
        expect { get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip } }.to emit_security_event('api.request.blocked').with(
          target: { type: 'token', id: token_record.id, datapass_id: '4242' },
          details: hash_including(
            reason: 'ip_not_allowed',
            jti: token_record.id,
            credential_type: 'token',
            datapass_id: '4242',
            ip: non_whitelisted_ip
          )
        )
      end

      it 'writes the blocked request event on a security_event line with the fields of a request line, the controller ones null' do
        logstash_output = StringIO.new
        allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))

        get url, headers: headers_params.merge('User-Agent' => 'curl'), env: { 'REMOTE_ADDR' => non_whitelisted_ip }

        security_event_line = logstash_output.string.lines.map { |line| JSON.parse(line) }.select { |line| line['tags'] == ['security_event'] }.sole
        expect(security_event_line).to include(
          'type' => 'siade',
          'request_id' => be_present,
          'ip' => non_whitelisted_ip,
          'method' => 'GET',
          'path' => url,
          'user_agent_raw' => 'curl',
          'controller' => nil,
          'status' => nil,
          'security_event_index' => 0,
          'security_events' => [hash_including('event' => 'api.request.blocked', 'details' => hash_including('outcome' => 'denied', 'reason' => 'ip_not_allowed'))]
        )
        expect(security_event_line).not_to have_key('request')
      end

      it 'rejects a token already known without querying the database' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip }

        queries = []
        subscriber = ActiveSupport::Notifications.subscribe('sql.active_record') { |*, payload| queries << payload[:sql] }
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip }
        ActiveSupport::Notifications.unsubscribe(subscriber)

        expect(queries).to be_empty
      end

      it 'returns error code 00107' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip }

        expect(response_json.dig(:errors, 0, :code)).to eq('00107')
      end

      it 'returns error message about IP not allowed' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => non_whitelisted_ip }

        expect(response_json).to have_json_error(
          detail: "Votre adresse IP n'est pas autorisée à utiliser ce jeton."
        )
      end
    end
  end

  context 'with IPs set on the token' do
    before { token_record.update!(allowed_ips: ['192.168.1.0/28']) }

    it 'allows a request from an IP of the token' do
      get url, headers: headers_params, env: { 'REMOTE_ADDR' => '192.168.1.5' }

      expect(response).not_to have_http_status(:forbidden)
    end

    it 'refuses a request from an IP outside the token list' do
      get url, headers: headers_params, env: { 'REMOTE_ADDR' => '8.8.8.8' }

      expect(response).to have_http_status(:forbidden)
    end

    context 'when the authorization request also has ranges' do
      before do
        AuthorizationRequestSecuritySettings.create!(authorization_request:, allowed_ips: ['192.168.1.0/30'])
      end

      it 'refuses an IP allowed by the token but not by the authorization request' do
        get url, headers: headers_params, env: { 'REMOTE_ADDR' => '192.168.1.10' }

        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  context 'when the request comes through the local reverse proxy' do
    let(:proxy_env) { { 'REMOTE_ADDR' => '127.0.0.1' } }

    before do
      AuthorizationRequestSecuritySettings.create!(
        authorization_request:,
        allowed_ips: ['51.91.107.0/24']
      )
    end

    it 'allows a client whose X-Forwarded-For address is whitelisted' do
      get url, headers: headers_params.merge('X-Forwarded-For' => '51.91.107.163'), env: proxy_env

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'ignores a client-supplied Forwarded header claiming a whitelisted address' do
      get url,
        headers: headers_params.merge('X-Forwarded-For' => '8.8.8.8', 'Forwarded' => 'for=51.91.107.163'),
        env: proxy_env

      expect(response).to have_http_status(:forbidden)
      expect(response_json.dig(:errors, 0, :code)).to eq('00107')
    end
  end
end
