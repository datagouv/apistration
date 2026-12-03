require 'rails_helper'

RSpec.describe SecurityEvent::LogSubscriber do
  subject(:emit) { described_class.new.emit(event) }

  let(:event) { { name: SecurityEvent::NOTIFICATION_NAME, payload:, context: } }
  let(:context) { {} }
  let(:payload) do
    {
      event: 'auth.session.closed',
      actor: { email: 'user@example.com', role: 'user' },
      target: { type: 'user', id: 'user-id' },
      details: { reason: 'logout' }
    }
  end
  let(:logstash_output) { StringIO.new }
  let(:dedicated_line) { JSON.parse(logstash_output.string) }

  before do
    allow(LogStasher).to receive(:logger).and_return(logstash_output)
  end

  context 'when emitted during a request' do
    let(:context) do
      {
        security_event_actor: { email: 'user@example.com', role: 'user' },
        SecurityEvent::REQUEST_CONTEXT_KEY => { request_id: 'request-id', ip: '203.0.113.4', method: 'DELETE', path: '/compte/se-deconnecter' }
      }
    end

    it 'writes a dedicated line carrying the context of the request under request, away from the access log columns' do
      emit

      expect(dedicated_line).to include(
        'type' => 'admin',
        'tags' => ['security_event'],
        'request' => { 'request_id' => 'request-id', 'ip' => '203.0.113.4', 'method' => 'DELETE', 'path' => '/compte/se-deconnecter' },
        'security_events' => [payload.deep_stringify_keys]
      )
    end

    it 'does not touch the request line' do
      emit

      expect(LogStasher.store).not_to have_key(:security_events)
    end
  end

  context 'when emitted without request context, as from a job run outside any request' do
    it 'writes a dedicated line without request context' do
      emit

      expect(dedicated_line).to include(
        'type' => 'admin',
        'tags' => ['security_event'],
        'security_events' => [payload.deep_stringify_keys]
      )
      expect(dedicated_line).not_to have_key('request')
    end
  end
end
