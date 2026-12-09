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
  let(:logged_payload) { payload.deep_merge(details: { outcome: 'success' }).deep_stringify_keys }
  let(:logstash_output) { StringIO.new }
  let(:dedicated_line) { JSON.parse(logstash_output.string) }

  before do
    allow(LogStasher).to receive(:logger).and_return(logstash_output)
  end

  it 'logs an event emitted without outcome as a success, the SIEM needing the status of every action' do
    emit

    expect(dedicated_line['security_events'].sole['details']).to eq('outcome' => 'success', 'reason' => 'logout')
  end

  context 'when the event was denied' do
    let(:payload) { super().merge(details: { reason: 'mfa_missing', outcome: 'denied' }) }

    it 'keeps the denied outcome and its reason' do
      emit

      expect(dedicated_line['security_events'].sole['details']).to eq('outcome' => 'denied', 'reason' => 'mfa_missing')
    end
  end

  context 'when emitted during a request, outside its controller' do
    let(:context) do
      {
        security_event_actor: { email: 'user@example.com', role: 'user' },
        SecurityEvent::REQUEST_CONTEXT_KEY => {
          request_id: 'request-id', ip: '203.0.113.4', method: 'DELETE', path: '/compte/se-deconnecter', user_agent_raw: 'Mozilla/5.0'
        }
      }
    end

    it 'writes a security_event line with the fields of a request line, filled from the context of the request' do
      emit

      expect(dedicated_line).to include(
        'type' => 'admin',
        'tags' => ['security_event'],
        'request_id' => 'request-id',
        'ip' => '203.0.113.4',
        'method' => 'DELETE',
        'path' => '/compte/se-deconnecter',
        'user_agent_raw' => 'Mozilla/5.0',
        'user' => { 'email' => 'user@example.com', 'role' => 'user' },
        'controller' => nil,
        'status' => nil,
        'security_event_index' => 0,
        'security_events' => [logged_payload]
      )
      expect(dedicated_line).not_to have_key('request')
    end
  end

  context 'when emitted without request context, as from a job run outside any request' do
    it 'writes a security_event line with the fields of a request line set to null' do
      emit

      expect(dedicated_line).to include(
        'type' => 'admin',
        'tags' => ['security_event'],
        'request_id' => nil,
        'method' => nil,
        'path' => nil,
        'status' => nil,
        'user' => nil,
        'security_event_index' => 0,
        'security_events' => [logged_payload]
      )
    end
  end
end
