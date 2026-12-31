require 'rails_helper'

RSpec.describe 'Security event logstash lines' do
  subject(:post_webhook) do
    post '/api/datapass/api_entreprise/webhook',
      params: body,
      headers: { 'Content-Type' => 'application/json', 'X-Hub-Signature-256' => signature, 'User-Agent' => 'DataPass/2.0' },
      env: { 'REMOTE_ADDR' => '203.0.113.4' }
  end

  let(:body) { build(:datapass_webhook, event: 'approve').to_json }
  let(:signature) { HubSignature.new(nil, body).compute_signature }
  let(:logstash_output) { StringIO.new }
  let(:logstash_lines) { logstash_output.string.lines.map { |line| JSON.parse(line) } }
  let(:request_lines) { logstash_lines.select { |line| line['tags'] == ['request'] } }

  before do
    host! 'entreprise.api.localtest.me'
    stub_brevo_contacts_upsert
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
  end

  context 'when a request emits several security events, as a DataPass approval' do
    it 'writes one complete request line per event, so that the SIEM reading security_events[0] sees them all' do
      post_webhook

      expect(request_lines.map { |line| line['security_events'].pluck('event') }).to contain_exactly(
        ['integration.datapass_webhook.received'],
        ['access.role.granted'],
        ['access.role.granted'],
        ['access.role.granted'],
        ['token.api_token.created']
      )
      expect(request_lines).to all(include(
        'type' => 'admin',
        'method' => 'POST',
        'path' => '/api/datapass/api_entreprise/webhook',
        'controller' => 'api/datapass_webhooks',
        'action' => 'api_entreprise',
        'status' => 200,
        'ip' => '203.0.113.4',
        'user_agent_raw' => 'DataPass/2.0',
        'user' => { 'email' => nil, 'role' => 'datapass' }
      ))
    end

    it 'numbers the lines of the request from 0 under the same request_id' do
      post_webhook

      expect(request_lines.pluck('security_event_index')).to eq((0...request_lines.size).to_a)
      expect(request_lines.pluck('request_id').uniq).to contain_exactly(be_present)
    end

    it 'logs the successful reception with the success outcome' do
      post_webhook

      expect(request_lines.first['security_events']).to contain_exactly(include(
        'event' => 'integration.datapass_webhook.received',
        'details' => include('outcome' => 'success', 'webhook_event' => 'approve')
      ))
    end

    it 'keeps none of these automatic events in the telex of the admins' do
      allow(Sentry).to receive(:capture_exception)

      expect { post_webhook }.not_to change(TelexEntry, :count)
      expect(Sentry).not_to have_received(:capture_exception)
    end

    it 'writes no separate security_event line, the request lines carrying every event' do
      post_webhook

      expect(logstash_lines.pluck('tags')).not_to include(['security_event'])
    end
  end

  context 'when the webhook is refused' do
    let(:signature) { 'sha256=forged' }

    it 'writes a single request line with the denied outcome and its reason' do
      post_webhook

      expect(request_lines.sole).to include(
        'status' => 401,
        'security_event_index' => 0,
        'security_events' => [include('event' => 'integration.datapass_webhook.received', 'details' => include('outcome' => 'denied', 'reason' => 'invalid_signature'))]
      )
    end
  end
end
