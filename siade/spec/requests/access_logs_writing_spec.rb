require 'rails_helper'

RSpec.describe 'Access logs written by siade', api: :entreprise do
  subject(:make_request) do
    get "/v4/dgfip/unites_legales/#{siren}/attestation_fiscale",
      params: api_entreprise_mandatory_params,
      headers: { 'Authorization' => "Bearer #{yes_jwt}", 'X-Request-Id' => request_id }
  end

  let(:siren) { valid_siren }
  let(:request_id) { SecureRandom.uuid }
  let(:written_rows) { WritableAccessLog.where(request_id:) }

  before do
    mock_dgfip_authenticate
    mock_valid_dgfip_attestation_fiscale(siren, valid_dgfip_user_id)
  end

  after { Rack::Attack.reset! }

  it 'writes exactly one row for a call, before answering it' do
    make_request

    expect(response).to have_http_status(:ok)
    expect(written_rows.pluck(:status, :controller)).to eq([%w[200 api_entreprise/v3_and_more/dgfip/attestations_fiscales]])
    expect(written_rows.sole.token_id).to be_present
  end

  context 'when the call emits two security events' do
    around do |example|
      subscriber = ActiveSupport::Notifications.subscribe('start_processing.action_controller') do
        2.times do |index|
          SecurityEvent.emit('api.request.blocked', target: { type: 'token', id: "jti-#{index}" }, actor: SecurityEvent.api_client_actor)
        end
      end

      example.run
    ensure
      ActiveSupport::Notifications.unsubscribe(subscriber)
    end

    it 'still writes a single row, although its request line was repeated' do
      allow(AccessLogRowBuilder).to receive(:new).and_call_original

      make_request

      expect(AccessLogRowBuilder).to have_received(:new).with(hash_including('security_event_index' => 1))
      expect(written_rows.count).to eq(1)
    end
  end

  context 'when the request line cannot be logged' do
    before { allow(Sentry).to receive(:capture_exception) }

    it 'answers 503 rather than the provider data without its row' do
      get "/v4/dgfip/unites_legales/#{siren}/attestation_fiscale",
        params: api_entreprise_mandatory_params,
        headers: { 'Authorization' => "Bearer #{yes_jwt}", 'X-Request-Id' => request_id, 'User-Agent' => (+"agent \xFF").force_encoding(Encoding::BINARY) }

      expect(response).to have_http_status(:service_unavailable)
      expect(Sentry).to have_received(:capture_exception).with(an_instance_of(WritableAccessLog::MissingRowsError))
    end
  end

  context 'when the insert fails' do
    let(:insert_error) { ActiveRecord::StatementInvalid.new('PG::InsufficientPrivilege') }

    before do
      allow(WritableAccessLog).to receive(:insert_all!).and_raise(insert_error)
      allow(Sentry).to receive(:capture_exception)
    end

    it 'answers 503 instead of the provider data, and reports the error' do
      make_request

      expect(response).to have_http_status(:service_unavailable)
      expect(response_json[:errors]).to contain_exactly(include(code: '00504'))
      expect(Sentry).to have_received(:capture_exception).with(insert_error)
    end
  end

  context 'when the connection could not be established once' do
    before do
      attempts = 0

      allow(WritableAccessLog).to receive(:insert_all!).and_wrap_original do |original, *args, **options|
        attempts += 1
        raise ActiveRecord::ConnectionNotEstablished if attempts == 1

        original.call(*args, **options)
      end
    end

    it 'retries the insert once, then answers 200 with its row written' do
      make_request

      expect(response).to have_http_status(:ok)
      expect(written_rows.count).to eq(1)
    end
  end

  context 'when the connection failed after the insert may have been sent' do
    before do
      allow(WritableAccessLog).to receive(:insert_all!).and_raise(ActiveRecord::ConnectionFailed)
      allow(Sentry).to receive(:capture_exception)
    end

    it 'does not retry it, so that the row cannot be written twice, and answers 503' do
      make_request

      expect(response).to have_http_status(:service_unavailable)
      expect(WritableAccessLog).to have_received(:insert_all!).once
    end
  end

  context 'when Kubernetes probes the general ping' do
    before { allow(WritableAccessLog).to receive(:insert_all!) }

    it 'answers without writing a row, so that probes neither fill access_logs nor fail with it' do
      get '/v3/ping'

      expect(response).to have_http_status(:ok)
      expect(WritableAccessLog).not_to have_received(:insert_all!)
    end
  end

  context 'when the writer is not configured, as on the VMs where Fluentd writes' do
    before do
      allow(AccessLogWriterRecord).to receive(:enabled?).and_return(false)
      allow(WritableAccessLog).to receive(:insert_all!)
    end

    it 'writes no row' do
      make_request

      expect(response).to have_http_status(:ok)
      expect(WritableAccessLog).not_to have_received(:insert_all!)
    end
  end

  context 'with a PostgreSQL user that may only insert into access_logs' do
    before do
      connection = WritableAccessLog.connection
      connection.execute('CREATE ROLE spec_access_logs_insert_only NOLOGIN')
      connection.execute('GRANT INSERT ON access_logs TO spec_access_logs_insert_only')
      connection.execute('SET LOCAL ROLE spec_access_logs_insert_only')
      WritableAccessLog.reset_column_information
    end

    it 'writes the row' do
      make_request
      WritableAccessLog.connection.execute('RESET ROLE')

      expect(response).to have_http_status(:ok)
      expect(written_rows.count).to eq(1)
    end
  end
end
