require 'rails_helper'

RSpec.describe 'DataPass webhook without a DataPass id' do
  subject(:post_webhook) do
    post path, params: body, headers: { 'Content-Type' => content_type, 'X-Hub-Signature-256' => 'sha256=forged' }
  end

  let(:content_type) { 'application/json' }

  before { host! 'entreprise.api.localtest.me' }

  %w[/api/datapass/api_entreprise/webhook /api/datapass/api_particulier/webhook].each do |webhook_path|
    context "when an unsigned text/plain body is posted on #{webhook_path}" do
      let(:path) { webhook_path }
      let(:content_type) { 'text/plain' }
      let(:body) { 'security probe' }

      it 'answers 401' do
        post_webhook

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  {
    'no data' => { event: 'approve' },
    'data without pass' => { event: 'approve', data: { other: 'value' } },
    'a pass without id' => { event: 'approve', data: { pass: { other: 'value' } } },
    'data as a string' => { event: 'approve', data: 'text' },
    'data as a list' => { event: 'approve', data: [{ pass: { id: 1 } }] },
    'pass as a string' => { event: 'approve', data: { pass: 'text' } }
  }.each do |description, payload|
    context "when an unsigned payload has #{description}" do
      let(:path) { '/api/datapass/api_entreprise/webhook' }
      let(:body) { payload.to_json }

      it 'answers 401 and reports the denied reception to the CISRT' do
        expect { post_webhook }.to emit_security_event('integration.datapass_webhook.received').with(
          actor: { email: nil, role: 'anonymous' },
          details: { webhook_event: 'approve', reason: 'invalid_signature', outcome: 'denied' }
        )

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
