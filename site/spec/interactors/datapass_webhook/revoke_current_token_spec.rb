require 'rails_helper'

RSpec.describe DatapassWebhook::RevokeCurrentToken, type: :interactor do
  subject { described_class.call(datapass_webhook_params.merge(authorization_request:)) }

  let(:token) { create(:token) }

  let(:authorization_request) { create(:authorization_request, tokens: [token]) }
  let(:datapass_webhook_params) { build(:datapass_webhook, event:) }

  context "when event is not 'revoke'" do
    let(:event) { 'whatever' }

    it { is_expected.to be_a_success }

    it 'does not archive current token' do
      expect {
        subject
      }.not_to change { Token.where.not(blacklisted_at: nil).count }
    end

    it 'emits no token revocation' do
      expect { subject }.not_to emit_security_event('token.api_token.revoked')
    end
  end

  context "when event is 'revoke'" do
    let(:event) { %w[revoke].sample }

    it { is_expected.to be_a_success }

    it 'does revoke current token' do
      expect {
        subject
      }.to change { Token.where.not(blacklisted_at: nil).count }
    end

    it 'emits a token revocation effective now' do
      expect { subject }.to emit_security_event('token.api_token.revoked').with(
        target: { type: 'token', id: token.id, datapass_id: authorization_request.external_id },
        details: { datapass_id: authorization_request.external_id, blacklisted_at: be_within(1.minute).of(Time.zone.now) }
      )
    end

    context 'when the demande has several tokens' do
      let(:other_token) { create(:token) }
      let(:already_revoked_token) { create(:token, blacklisted_at: 1.day.ago) }
      let(:authorization_request) { create(:authorization_request, tokens: [token, other_token, already_revoked_token]) }

      it 'emits a revocation for each token it revokes, none for a token revoked before' do
        events = SecurityEventRecorder.new.record { subject }.select { |event| event[:event] == 'token.api_token.revoked' }

        expect(events.map { |event| event[:target][:id] }).to contain_exactly(token.id, other_token.id)
      end
    end

    it 'emits the end of each active delegation of the authorization request' do
      delegation = create(:editor_delegation, authorization_request:)

      expect { subject }.to emit_security_event('delegation.editor.revoked').with(
        target: { type: 'editor_delegation', id: delegation.id, datapass_id: delegation.authorization_request.external_id, editor_name: delegation.editor.name },
        details: { source: 'datapass_revoke', editor_id: delegation.editor_id, datapass_id: authorization_request.external_id }
      )
    end

    it 'emits no delegation end when the revocation rolls back' do
      create(:editor_delegation, authorization_request:)
      allow(authorization_request).to receive(:update!).and_raise(ActiveRecord::StatementInvalid)

      events = SecurityEventRecorder.new.record { expect { subject }.to raise_error(ActiveRecord::StatementInvalid) }

      expect(events.pluck(:event)).not_to include('delegation.editor.revoked')
    end

    it 'does update the authorization request status' do
      expect {
        subject
      }.to change { AuthorizationRequest.where(status: 'revoked').count }
    end

    context 'when the demande has no token yet' do
      let(:authorization_request) { create(:authorization_request, status: 'validated', validated_at: 1.day.ago) }

      it 'revokes the demande, so that no token can be created on it' do
        subject

        expect(authorization_request.reload.status).to eq('revoked')
        expect(authorization_request).not_to be_eligible_for_token_creation
      end
    end
  end

  context "when event is 'revoke' on an editor delegation request without token" do
    let(:event) { 'revoke' }
    let(:authorization_request) { create(:authorization_request) }
    let!(:delegation) { create(:editor_delegation, authorization_request:) }

    before { create(:editor_delegation_request, authorization_request:) }

    it 'revokes the authorization request and its delegation' do
      subject

      expect(authorization_request.reload.status).to eq('revoked')
      expect(delegation.reload.revoked_at).to be_present
    end
  end
end
