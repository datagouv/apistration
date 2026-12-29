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

  describe 'when it is revoked while reopened' do
    before { receive_webhook('revoke', state: 'draft', fired_at: 2.days.ago) }

    %w[update submit request_changes refuse transfer].each do |event|
      it "stays revoked with its validated scopes on #{event}" do
        receive_webhook(event, state: 'submitted')

        expect(authorization_request.status).to eq('revoked')
        expect(authorization_request.scopes).to eq(validated_scopes)
        expect(authorization_request).not_to be_eligible_for_token_creation
      end
    end

    it 'is open again once DataPass approves it after the revocation' do
      receive_webhook('submit', state: 'submitted', fired_at: 1.day.ago)
      receive_webhook('approve', state: 'validated')

      expect(authorization_request.status).to eq('validated')
      expect(authorization_request.scopes).to match_array(requested_scopes)
      expect(authorization_request).to be_eligible_for_token_creation
    end

    it 'can still be archived' do
      receive_webhook('archive', state: 'archived')

      expect(authorization_request.status).to eq('archived')
    end
  end

  context 'when it is approved again for a modality without token' do
    let(:kind) { 'api_particulier' }
    let(:validated_scopes) { %w[entreprises associations] }

    {
      'after its revocation' => %w[revoke draft],
      'after a transfer while reopened' => %w[transfer submitted],
      'after a mere reopening' => %w[reopen draft]
    }.each do |history, (event, state)|
      it "takes the approved scopes and drops the others #{history}" do
        receive_webhook(event, state:, fired_at: 1.day.ago)
        receive_webhook('approve', state: 'validated', modalities: %w[formulaire_qf])

        expect(authorization_request.scopes).to match_array(requested_scopes)
      end
    end
  end

  %w[api_entreprise api_particulier api_particulier_demarche_numerique].each do |webhook_kind|
    describe "when an older approval arrives late on #{webhook_kind}" do
      let(:kind) { webhook_kind }

      before do
        create(:editor, apis: [authorization_request.api], form_uids: ['api-entreprise'])
        receive_webhook('revoke', state: 'revoked', fired_at: 1.day.ago)
      end

      it 'changes nothing once the request is revoked' do
        expect { receive_webhook('approve', state: 'validated', fired_at: 2.days.ago) }.not_to(change { access })
      end

      it 'changes nothing once the request is archived' do
        receive_webhook('archive', state: 'archived', fired_at: 12.hours.ago)
        expect(authorization_request.status).to eq('archived')

        expect { receive_webhook('approve', state: 'validated', fired_at: 18.hours.ago) }.not_to(change { access })
      end
    end
  end

  describe 'when an admin suspended it' do
    before { authorization_request.update!(suspended_at: 1.hour.ago) }

    %w[approve reopen submit refuse revoke archive].each do |event|
      it "stays suspended on #{event}" do
        receive_webhook(event, state: 'validated')

        expect(authorization_request).to be_suspended
      end
    end

    it 'stays suspended when an approval reopens it after a revocation' do
      receive_webhook('revoke', state: 'revoked', fired_at: 1.day.ago)
      receive_webhook('approve', state: 'validated')

      expect(authorization_request.status).to eq('validated')
      expect(authorization_request).to be_suspended
      expect(authorization_request).not_to be_eligible_for_token_creation
    end

    it 'gets no token from an approval' do
      token.destroy!

      expect { receive_webhook('approve', state: 'validated') }.not_to change(Token, :count)
    end

    it 'is not delegated to the editor of its form by an approval' do
      create(:editor, apis: [authorization_request.api], form_uids: ['api-entreprise'])

      expect { receive_webhook('approve', state: 'validated') }.not_to change(EditorDelegation, :count)
    end
  end

  it 'ignores an approval between two revocations, even after the first one is delivered again' do
    receive_webhook('revoke', state: 'revoked', fired_at: 1.day.ago)
    receive_webhook('revoke', state: 'revoked', fired_at: 3.days.ago)
    receive_webhook('approve', state: 'validated', fired_at: 2.days.ago)

    expect(authorization_request.status).to eq('revoked')
  end

  it 'stays revoked when its revocation is delivered again and interrupted before its end' do
    receive_webhook('revoke', state: 'draft', fired_at: 1.day.ago)
    allow(DatapassWebhook::RevokeCurrentToken).to receive(:call!).and_raise(ActiveRecord::ConnectionNotEstablished)

    expect { receive_webhook('revoke', state: 'draft', fired_at: 1.day.ago) }.to raise_error(ActiveRecord::ConnectionNotEstablished)

    expect(authorization_request.reload.status).to eq('revoked')
  end

  it 'is closed to token creation as soon as its revocation is received, even interrupted before its end' do
    allow(DatapassWebhook::RevokeCurrentToken).to receive(:call!).and_raise(ActiveRecord::ConnectionNotEstablished)

    expect { receive_webhook('revoke', state: 'revoked') }.to raise_error(ActiveRecord::ConnectionNotEstablished)

    expect(authorization_request.reload).not_to be_eligible_for_token_creation
  end

  it 'still revokes the tokens when a revocation interrupted halfway is delivered again' do
    authorization_request.update!(status: 'revoked', last_update: 1.day.ago)

    receive_webhook('revoke', state: 'revoked', fired_at: 1.day.ago)

    expect(authorization_request.tokens.active).to be_empty
  end
end
