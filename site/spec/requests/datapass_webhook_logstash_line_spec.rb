require 'rails_helper'

RSpec.describe 'DataPass webhook logstash line' do
  subject(:post_webhook) do
    post '/api/datapass/v2/api_entreprise/webhook',
      params: body,
      headers: {
        'Content-Type' => 'application/json',
        'X-Hub-Signature-256' => HubSignature.new(nil, body).compute_signature
      }
  end

  let(:payload) { build(:datapass_webhook_v2, event: 'approve', demarche: 'editeurs') }
  let(:body) { payload.to_json }

  let(:logstash_output) { StringIO.new }
  let(:logstash_line) { JSON.parse(logstash_output.string.lines.last) }

  before do
    host! 'entreprise.api.localtest.me'
    stub_brevo_contacts_upsert
    allow(LogStasher).to receive_messages(logger: Logger.new(logstash_output), log_controller_parameters: true)
  end

  it 'logs only the event and the ids of the webhook for the SIEM' do
    post_webhook

    expect(logstash_line['parameters']).to eq(
      'event' => 'approve',
      'model_id' => payload['model_id'],
      'model_type' => 'authorization_request/api_entreprise',
      'fired_at' => payload['fired_at']
    )
  end

  it 'still hands the full payload to DataPass processing, creating the token on approval' do
    expect { post_webhook }.to change(Token, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body['token_id']).to eq(Token.last.id)
  end
end
