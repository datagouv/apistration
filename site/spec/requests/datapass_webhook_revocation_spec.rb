require 'rails_helper'

RSpec.describe 'DataPass v2 revocation webhooks' do
  let(:validated_scopes) { %w[entreprises] }
  let(:requested_scopes) { %w[entreprises attestations_fiscales] }
  let(:kind) { 'api_particulier' }
  let(:api) { 'particulier' }

  let!(:authorization_request) do
    create(:authorization_request, :with_all_contacts, api:, status: 'validated', validated_at: 3.days.ago, scopes: validated_scopes)
  end
  let!(:token) { create(:token, authorization_request:, scopes: validated_scopes) }
  let!(:delegation) { create(:editor_delegation, authorization_request:) }

  before { stub_brevo_contacts_upsert }

  def habilitation(state, type: kind)
    { authorization_request_class: "AuthorizationRequest::#{type.camelize}", state:, revoked: false }
  end

  def revocation_payload(state:, authorizations:)
    data = build(:datapass_webhook_data_v2, state:, data: build(:datapass_webhook_data_data_v2, scopes: requested_scopes))
    data = data.merge('authorizations' => authorizations) if authorizations

    build(:datapass_webhook_v2, event: 'revoke', model_id: authorization_request.external_id.to_i, model_type: "authorization_request/#{kind}", data:)
  end

  def receive_revocation(state:, authorizations:)
    body = revocation_payload(state:, authorizations:).to_json

    host! "#{api}.api.localtest.me"
    post "/api/datapass/v2/#{kind}/webhook",
      params: body,
      headers: { 'Content-Type' => 'application/json', 'X-Hub-Signature-256' => HubSignature.new(nil, body).compute_signature }

    expect(response).to have_http_status(:ok)
  end

  shared_examples 'the access is kept' do
    it 'keeps the tokens, the delegations and the validated request' do
      receive_revocation(state:, authorizations:)

      expect(token.reload).to be_active
      expect(delegation.reload.revoked_at).to be_nil
      expect(authorization_request.reload).to have_attributes(status: 'validated', scopes: validated_scopes)
    end

    it 'keeps the contacts and the ProConnect identity of the applicant' do
      demandeur = create(:user, email: 'applicant@gouv.fr', oauth_api_gouv_id: '1234')

      expect { receive_revocation(state:, authorizations:) }.not_to(change { authorization_request.user_authorization_request_roles.pluck(:role, :user_id) })

      expect(demandeur.reload.oauth_api_gouv_id).to eq('1234')
    end

    it 'emits no end of access' do
      events = SecurityEventRecorder.new.record { receive_revocation(state:, authorizations:) }

      expect(events.pluck(:event)).not_to include('token.api_token.revoked', 'delegation.editor.revoked')
    end
  end

  shared_examples 'the access is closed' do
    it 'revokes the tokens and the delegations, and closes the request to new tokens' do
      receive_revocation(state:, authorizations:)

      expect(token.reload).not_to be_active
      expect(delegation.reload.revoked_at).to be_present
      expect(authorization_request.reload.status).to eq('revoked')
      expect(authorization_request).not_to be_eligible_for_token_creation
    end
  end

  %w[api_entreprise api_particulier api_particulier_demarche_numerique].each do |webhook_kind|
    context "with a webhook on #{webhook_kind}" do
      let(:kind) { webhook_kind }
      let(:api) { webhook_kind[/entreprise|particulier/] }

      context 'when an obsolete habilitation is revoked and the current one is still active' do
        let(:state) { 'validated' }
        let(:authorizations) { [habilitation('obsolete'), habilitation('active')] }

        it_behaves_like 'the access is kept'
      end

      context 'when the last active habilitation is revoked' do
        let(:state) { 'revoked' }
        let(:authorizations) { [habilitation('obsolete'), habilitation('revoked')] }

        it_behaves_like 'the access is closed'
      end
    end
  end

  %w[draft submitted changes_requested].each do |reopening_state|
    context "when the request is reopened (#{reopening_state})" do
      let(:state) { reopening_state }

      context 'when an obsolete habilitation is revoked and the current one is still active' do
        let(:authorizations) { [habilitation('obsolete'), habilitation('active')] }

        it_behaves_like 'the access is kept'
      end

      context 'when the active habilitation is revoked' do
        let(:authorizations) { [habilitation('revoked')] }

        it_behaves_like 'the access is closed'
      end
    end
  end

  context 'when the request was transferred during its reopening' do
    before { authorization_request.update!(status: 'submitted') }

    it 'does not apply the requested scopes when an obsolete habilitation is revoked' do
      receive_revocation(state: 'submitted', authorizations: [habilitation('obsolete'), habilitation('active')])

      expect(token.reload).to be_active
      expect(authorization_request.reload.scopes).to eq(validated_scopes)
    end
  end

  context 'when only the linked FranceConnect habilitation is revoked' do
    let(:state) { 'validated' }
    let(:authorizations) { [habilitation('active'), habilitation('revoked', type: 'france_connect')] }

    it_behaves_like 'the access is kept'
  end

  context 'when the API habilitation is revoked and only the linked FranceConnect one is still active' do
    let(:state) { 'validated' }
    let(:authorizations) { [habilitation('revoked'), habilitation('active', type: 'france_connect')] }

    it_behaves_like 'the access is closed'
  end

  context 'when the request is revoked as a whole, whatever its habilitations say' do
    let(:state) { 'revoked' }
    let(:authorizations) { [habilitation('active')] }

    it_behaves_like 'the access is closed'
  end

  context 'when DataPass does not list the habilitations' do
    let(:state) { 'validated' }
    let(:authorizations) { nil }

    it_behaves_like 'the access is closed'
  end
end
