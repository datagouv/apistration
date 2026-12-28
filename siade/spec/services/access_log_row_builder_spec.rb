RSpec.describe AccessLogRowBuilder do
  subject(:row) { described_class.new(line).perform }

  let(:request_line) do
    {
      'method' => 'GET',
      'path' => '/v3/insee/sirene/unites_legales/418166096',
      'format' => 'json',
      'controller' => 'api_entreprise/v3_and_more/insee/unites_legales',
      'action' => 'show',
      'status' => 200,
      'duration' => 12.34,
      'view' => 0.5,
      'ip' => '1.2.3.4',
      'route' => 'api_entreprise/v3_and_more/insee/unites_legales#show',
      'request_id' => '6b1b5b7e-1d1a-4b55-9c1e-2a3f3c8d9e10',
      'parameters' => { 'siren' => '418166096', 'recipient' => '13002526500013' },
      'user_access' => {
        'jti' => '0c0c3b0e-8f3a-4c1e-b2b6-6c1f5e0a9d21',
        'authorization_request_id' => '1d4b2f3a-5e6f-4a7b-8c9d-0e1f2a3b4c5d',
        'token_type' => 'token'
      },
      'retriever_cached' => true,
      'api_version' => 'v3',
      'should_be_stored_in_database' => true,
      'type' => 'siade',
      'domain' => 'api.gouv.fr',
      '@timestamp' => '2026-12-10T10:00:00.123Z',
      '@version' => '1',
      'source' => 'siadelibre_watchdoge1',
      'tags' => ['request']
    }
  end

  let(:line) { request_line }

  it 'fills every column of the access_logs mapping from a request line' do
    expect(row).to eq(
      'timestamp' => '2026-12-10T10:00:00.123Z',
      'action' => 'show',
      'api_version' => 'v3',
      'host' => Socket.gethostname[/^[^.]+/],
      'method' => 'GET',
      'path' => '/v3/insee/sirene/unites_legales/418166096',
      'route' => 'api_entreprise/v3_and_more/insee/unites_legales#show',
      'controller' => 'api_entreprise/v3_and_more/insee/unites_legales',
      'duration' => '12.34',
      'status' => '200',
      'ip' => '1.2.3.4',
      'source' => 'siadelibre_watchdoge1',
      'cached' => true,
      'token_id' => '0c0c3b0e-8f3a-4c1e-b2b6-6c1f5e0a9d21',
      'authorization_request_id' => '1d4b2f3a-5e6f-4a7b-8c9d-0e1f2a3b4c5d',
      'token_type' => 'token',
      'params' => { 'siren' => '418166096', 'recipient' => '13002526500013' },
      'request_id' => '6b1b5b7e-1d1a-4b55-9c1e-2a3f3c8d9e10',
      'should_be_stored_in_database' => true
    )
  end

  it 'takes the token id from the jti of user_access' do
    expect(row['token_id']).to eq('0c0c3b0e-8f3a-4c1e-b2b6-6c1f5e0a9d21')
  end

  it 'stores status and duration as text, as the stats and pings views compare them' do
    expect(row.values_at('status', 'duration')).to eq(%w[200 12.34])
  end

  it 'writes NULL for the fields a line does not carry, as Fluentd did, rather than the column defaults' do
    expect(described_class.new(request_line.except('parameters', 'should_be_stored_in_database')).perform)
      .to include('params' => nil, 'should_be_stored_in_database' => nil)
  end

  context 'with a dedicated security event line' do
    let(:line) { request_line.merge('tags' => ['security_event'], 'security_event_index' => 0) }

    it 'ignores it' do
      expect(row).to be_nil
    end
  end

  context 'with the first line of a request that emitted security events' do
    let(:line) { request_line.merge('security_event_index' => 0) }

    it 'keeps it' do
      expect(row).to include('request_id' => '6b1b5b7e-1d1a-4b55-9c1e-2a3f3c8d9e10')
    end
  end

  context 'with a repetition of a request line for its next security event' do
    let(:line) { request_line.merge('security_event_index' => 1) }

    it 'ignores it' do
      expect(row).to be_nil
    end
  end

  context 'with a line not to be stored in database' do
    let(:line) { request_line.merge('should_be_stored_in_database' => false) }

    it 'keeps it, flagged' do
      expect(row).to include('should_be_stored_in_database' => false)
    end
  end

  context 'with an MCP tool call' do
    let(:line) do
      request_line.merge(
        'controller' => 'mcp',
        'route' => 'search_entreprise',
        'parameters' => { 'query' => 'dinum' }
      ).except('api_version')
    end

    it 'stores its parameters in params' do
      expect(row).to include('route' => 'search_entreprise', 'params' => { 'query' => 'dinum' })
    end
  end

  context 'with a request id sent by the client that is not a UUID' do
    let(:line) { request_line.merge('request_id' => 'client-trace-42') }

    it 'stores the row without request id rather than failing the insert' do
      expect(row).to include('request_id' => nil, 'path' => '/v3/insee/sirene/unites_legales/418166096')
    end
  end
end
