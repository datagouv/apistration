RSpec.describe SecurityEventRequestContext do
  subject(:request_context) do
    captured = nil
    described_class.new(->(_env) { captured = Rails.event.context[SecurityEvent::REQUEST_CONTEXT_KEY] }).call(env)
    captured
  end

  after { Rails.event.clear_context }

  let(:env) do
    Rack::MockRequest.env_for(
      'https://entreprise.api.gouv.fr/api/attestations/reusable-secret?x=1',
      'REMOTE_ADDR' => '1.2.3.4', 'HTTP_USER_AGENT' => 'curl', 'action_dispatch.request_id' => 'request-id'
    )
  end

  it 'never exposes the attestation token carried in the path to the security event lines' do
    expect(request_context).to include(path: '/api/attestations/[FILTERED]')
  end

  it 'gives the security event lines written outside a controller the request fields of a request line' do
    expect(request_context).to eq(
      request_id: 'request-id', ip: '1.2.3.4', method: 'GET', path: '/api/attestations/[FILTERED]', domain: 'gouv.fr', user_agent_raw: 'curl'
    )
  end

  context 'with an HTTP method Rails does not know' do
    let(:env) { Rack::MockRequest.env_for('/v3/insee/sirene/unites_legales/123', method: 'BREW') }

    it 'keeps the method without validating it, so the request still reaches Rack::Attack' do
      expect(request_context).to include(method: 'BREW')
    end
  end

  context 'with a method overridden by a _method param' do
    let(:env) { Rack::MockRequest.env_for('/', method: 'DELETE', 'rack.methodoverride.original_method' => 'POST') }

    it 'logs the method of the request line, to match them' do
      expect(request_context).to include(method: 'POST')
    end
  end
end
