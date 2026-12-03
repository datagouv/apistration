require 'rails_helper'

RSpec.describe 'Security event logstash lines' do
  subject(:approve_authorization_request) do
    post '/api/datapass/api_entreprise/webhook',
      params: body,
      headers: { 'Content-Type' => 'application/json', 'X-Hub-Signature-256' => HubSignature.new(nil, body).compute_signature },
      env: { 'REMOTE_ADDR' => '203.0.113.4' }
  end

  let(:body) { build(:datapass_webhook, event: 'approve').to_json }
  let(:logstash_output) { StringIO.new }
  let(:logstash_lines) { logstash_output.string.lines.map { |line| JSON.parse(line) } }
  let(:security_event_lines) { logstash_lines.select { |line| line['tags'] == ['security_event'] } }
  let(:request_line) { logstash_lines.find { |line| line['tags'] == ['request'] } }

  before do
    host! 'entreprise.api.localtest.me'
    stub_brevo_contacts_upsert
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
  end

  it 'writes each security event of a DataPass approval on its own line, as the only element of security_events' do
    approve_authorization_request

    expect(security_event_lines.map { |line| line['security_events'].pluck('event') }).to include(
      ['integration.datapass_webhook.received'],
      ['token.api_token.created'],
      ['access.role.granted']
    )
    expect(security_event_lines).to all(include('security_events' => contain_exactly(kind_of(Hash))))
  end

  it 'gives every security event line the context of its request, to group them and find the request line' do
    approve_authorization_request

    expect(security_event_lines).to be_present
    expect(security_event_lines).to all(include(
      'type' => 'admin',
      'request' => {
        'request_id' => request_line.fetch('request_id').presence,
        'ip' => '203.0.113.4',
        'method' => 'POST',
        'path' => '/api/datapass/api_entreprise/webhook'
      }
    ))
  end

  it 'no longer puts security events on the request line' do
    approve_authorization_request

    expect(request_line).not_to have_key('security_events')
  end
end
