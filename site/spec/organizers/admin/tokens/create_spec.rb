require 'rails_helper'

RSpec.describe Admin::Tokens::Create, type: :organizer do
  subject { described_class.call(authorization_request:, exp_date: nil, allowed_ips_text: '203.0.113.10', admin:, namespace: 'entreprise') }

  let(:admin) { create(:user, :admin) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, status: 'validated', validated_at: 1.day.ago, api: 'entreprise') }

  it { is_expected.to be_a_success }

  it 'creates a token' do
    expect { subject }.to change(Token, :count).by(1)
  end

  it 'emits a token creation by the admin' do
    expect { subject }.to emit_security_event('token.api_token.created').with(
      actor: { email: admin.email, role: 'admin' },
      target: { type: 'token', id: kind_of(String), datapass_id: authorization_request.external_id },
      details: hash_including(source: 'admin', datapass_id: authorization_request.external_id, allowed_ips: ['203.0.113.10/32'])
    )
  end

  it 'records an admin activity' do
    expect { subject }.to change(AdminActivity, :count).by(1)

    expect(AdminActivity.last).to have_attributes(
      name: 'token_created',
      admin:,
      namespace: 'entreprise',
      entity: Token.last
    )
  end

  it 'stores the token details in the activity' do
    subject

    expect(AdminActivity.last.after_attributes).to eq(
      'exp' => Token.last.exp,
      'scopes' => Token.last.scopes,
      'allowed_ips' => ['203.0.113.10/32']
    )
  end

  context 'without IPs' do
    subject { described_class.call(authorization_request:, exp_date: nil, allowed_ips_text: '', admin:, namespace: 'entreprise') }

    it 'creates no token and records no activity' do
      expect { subject }.not_to change(Token, :count)
      expect(subject).to be_a_failure
      expect(AdminActivity.count).to eq(0)
    end
  end

  context 'when the demande was revoked after the admin opened the form' do
    before { authorization_request.revoke! }

    it 'creates no token' do
      expect { subject }.not_to change(Token, :count)
      expect(subject).to be_a_failure
    end
  end
end
