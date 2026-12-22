require 'rails_helper'

RSpec.describe 'DataPass webhooks on an authorization request already validated' do
  let(:validated_scopes) { %w[entreprises] }
  let(:requested_scopes) { %w[entreprises attestations_fiscales] }
  let(:kind) { 'api_entreprise' }
  let(:last_approval) { 3.days.ago }

  let!(:authorization_request) do
    create(
      :authorization_request,
      :with_all_contacts,
      api: kind[/entreprise|particulier/],
      status: 'validated',
      validated_at: last_approval,
      last_update: last_approval,
      scopes: validated_scopes
    )
  end
  let!(:token) { create(:token, authorization_request:, scopes: validated_scopes) }

  before do
    stub_brevo_contacts_upsert
    allow(AuthorizationRequestConditionFacade).to receive(:new).and_return(
      double(demandeur_first_name_is_run?: false, demandeur_last_name_is_run?: false)
    )
  end

  def payload(event, state:, fired_at:, modalities:)
    data = build(:datapass_webhook_data_v2, state:, data: build(:datapass_webhook_data_data_v2, scopes: requested_scopes, modalities:))

    build(:datapass_webhook_v2, event:, fired_at: fired_at.to_i, model_id: authorization_request.external_id.to_i, data:)
  end

  def receive_webhook(event, state:, fired_at: Time.zone.now, modalities: %w[params])
    host! "#{authorization_request.api}.api.localtest.me"
    body = payload(event, state:, fired_at:, modalities:).to_json

    post "/api/datapass/v2/#{kind}/webhook",
      params: body,
      headers: { 'Content-Type' => 'application/json', 'X-Hub-Signature-256' => HubSignature.new(nil, body).compute_signature }

    expect(response).to have_http_status(:ok)
    authorization_request.reload
  end

  def access
    {
      authorization_request: authorization_request.reload.attributes,
      contacts: authorization_request.user_authorization_request_roles.order(:id).pluck(:role, :user_id),
      active_delegations: EditorDelegation.active.count,
      tokens: Token.order(:id).map(&:attributes),
      jobs: ActiveJob::Base.queue_adapter.enqueued_jobs.size
    }
  end

  describe 'when it is transferred while reopened' do
    before { receive_webhook('transfer', state: 'submitted') }

    it 'belongs to the new applicant and stays validated, the reopening being still under review' do
      expect(authorization_request.demandeur.email).to eq('applicant@gouv.fr')
      expect(authorization_request.status).to eq('validated')
    end

    it 'gives no access to the contacts of the draft before its approval' do
      expect(authorization_request.contact_technique.email).not_to eq('tech@gouv.fr')
      expect(authorization_request.contact_metier.email).not_to eq('metier@gouv.fr')

      receive_webhook('approve', state: 'validated')

      expect(authorization_request.contact_technique.email).to eq('tech@gouv.fr')
      expect(authorization_request.contact_metier.email).to eq('metier@gouv.fr')
    end

    it 'keeps the validated scopes when the reopening is refused' do
      receive_webhook('refuse', state: 'validated')

      expect(authorization_request.scopes).to eq(validated_scopes)
    end

    it 'keeps the validated scopes when the draft is updated' do
      receive_webhook('update', state: 'draft')

      expect(authorization_request.scopes).to eq(validated_scopes)
    end

    it 'puts the requested scopes in service once the reopening is approved' do
      receive_webhook('approve', state: 'validated')

      expect(authorization_request.scopes).to match_array(requested_scopes)
      expect(token.reload.scopes).to match_array(requested_scopes)
    end
  end

  it 'keeps the validated scopes of a reopened request already recorded as submitted' do
    authorization_request.update!(status: 'submitted')

    receive_webhook('update', state: 'draft')

    expect(authorization_request.scopes).to eq(validated_scopes)
  end
end
