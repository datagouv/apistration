RSpec.describe 'Propagation of token and authorization request changes', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers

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

  def distinct_url
    extract_without_context_url_for(
      controller: 'api_entreprise/v3_and_more/opqibi/certifications_ingenierie',
      api_version: 3,
      action: 'show',
      siren: format('%09d', SecureRandom.random_number(10**9)),
      only_path: true
    )
  end

  def call_api(from: '192.168.1.50')
    get distinct_url, headers: { 'Authorization' => "Bearer #{jwt}" }, env: { 'REMOTE_ADDR' => from }

    response
  end

  def be_accepted
    have_http_status(:unprocessable_content)
  end

  describe 'a ban' do
    it 'rejects the token at most 10 seconds after it was banned' do
      expect(call_api).to be_accepted

      token_record.update!(blacklisted_at: 1.second.ago)
      travel 11.seconds

      expect(call_api).to have_http_status(:unauthorized)
    end

    it 'applies a ban scheduled for later on its date, without waiting for a reload' do
      token_record.update!(blacklisted_at: 5.seconds.from_now)

      expect(call_api).to be_accepted

      travel 6.seconds

      expect(call_api).to have_http_status(:unauthorized)
    end
  end

  describe 'a change of the authorization request security settings' do
    let!(:security_settings) do
      AuthorizationRequestSecuritySettings.create!(authorization_request:, allowed_ips: ['192.168.1.0/24'])
    end

    it 'applies new allowed IPs at most 10 seconds after the change' do
      expect(call_api(from: '192.168.1.50')).to be_accepted
      expect(call_api(from: '10.0.0.1')).to have_http_status(:forbidden)

      security_settings.update!(allowed_ips: ['10.0.0.0/8'])
      travel 11.seconds

      expect(call_api(from: '10.0.0.1')).to be_accepted
      expect(call_api(from: '192.168.1.50')).to have_http_status(:forbidden)
    end
  end

  describe 'a token deleted from the database' do
    it 'is rejected at the next reload, never served from the cache' do
      expect(call_api).to be_accepted

      token_record.destroy!
      travel 11.seconds

      expect(call_api).to have_http_status(:unauthorized)
    end

    it 'stays rejected when the database becomes unavailable afterwards' do
      expect(call_api).to be_accepted

      token_record.destroy!
      travel 11.seconds
      expect(call_api).to have_http_status(:unauthorized)

      allow(Token).to receive(:find).and_raise(ActiveRecord::ConnectionNotEstablished)

      expect(call_api).to have_http_status(:internal_server_error)
    end
  end

  describe 'when the database is unavailable or too slow to reload the token' do
    before do
      allow(MonitoringService.instance).to receive(:track_with_added_context)
    end

    [ActiveRecord::ConnectionNotEstablished, ActiveRecord::QueryCanceled, ActiveRecord::PreparedStatementCacheExpired].each do |database_error|
      context "with #{database_error}" do
        it 'keeps serving the last known token and raises an alert' do
          expect(call_api).to be_accepted

          allow(Token).to receive(:find).and_raise(database_error)
          travel 11.seconds

          expect(call_api).to be_accepted
          expect(MonitoringService.instance).to have_received(:track_with_added_context)
            .with(:warn, 'JwtUser served stale: database reload failed', hash_including(token_id: token_record.id), fingerprint: ['jwt_user_served_stale'])
        end

        it 'fails when the token was never cached' do
          allow(Token).to receive(:find).and_raise(database_error)

          expect(call_api).to have_http_status(:internal_server_error)
        end
      end
    end

    context 'when the database answers in more than 500 ms, below its default timeout' do
      def slow_down_database
        allow(Token).to receive(:find).and_wrap_original do |find, *args|
          Token.connection.execute('SELECT pg_sleep(0.7)')
          find.call(*args)
        end
      end

      it 'accepts a token that was never cached, having no last known token to serve' do
        slow_down_database

        expect(call_api).to be_accepted
        expect(MonitoringService.instance).not_to have_received(:track_with_added_context)
      end

      it 'does not wait for the reload of a cached token: serves the last known one and raises an alert' do
        expect(call_api).to be_accepted

        slow_down_database
        travel 11.seconds

        expect(call_api).to be_accepted
        expect(MonitoringService.instance).to have_received(:track_with_added_context)
          .with(:warn, 'JwtUser served stale: database reload failed', hash_including(error_class: 'ActiveRecord::QueryCanceled'), fingerprint: ['jwt_user_served_stale'])
      end
    end
  end
end
