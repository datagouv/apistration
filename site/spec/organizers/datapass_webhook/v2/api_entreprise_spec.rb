# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DatapassWebhook::V2::APIEntreprise, type: :interactor do
  subject { described_class.call(datapass_webhook_params) }

  let(:datapass_webhook_params) do
    build(
      :datapass_webhook_v2,
      event: 'approve',
      demarche: 'editeurs'
    )
  end

  let(:token) { create(:token) }

  before do
    stub_brevo_contacts_upsert
  end

  it_behaves_like 'datapass webhooks', 'v2'

  it 'creates one contact metier' do
    expect { subject }.to change(UserAuthorizationRequestRole.where(role: 'contact_metier'), :count).by(1)
  end

  it 'creates an authorization request with entreprise api, demarche and public id' do
    expect(subject.authorization_request.api).to eq('entreprise')
    expect(subject.authorization_request.demarche).to eq('api-entreprise')
    expect(subject.authorization_request.public_id).to be_present
  end

  describe 'when contact metier is empty (non-regression test)' do
    before do
      %w[family_name given_name email phone_number job_title].each do |attribute|
        datapass_webhook_params['data']['data']["contact_metier_#{attribute}"] = nil
      end
    end

    it 'creates the authorization request without contact metier' do
      expect { subject }.to change(AuthorizationRequest, :count).by(1)
    end
  end

  describe 'when the form belongs to an editor' do
    let!(:editor) { create(:editor, form_uids: ['api-entreprise']) }

    it 'creates an editor delegation attributed to datapass_auto' do
      expect { subject }.to change(EditorDelegation, :count).by(1)

      expect(EditorDelegation.last.editor).to eq(editor)
      expect(EditorDelegation.last).to be_datapass_auto
    end

    it 'still creates a token: the editor is not ready with its editor tokens' do
      expect { subject }.to change(Token, :count).by(1)
    end

    context 'when the editor is ready with its editor tokens' do
      let!(:editor) { create(:editor, :editor_tokens_ready, form_uids: ['api-entreprise']) }

      it 'creates no token: the editor calls the API with its own tokens' do
        expect { subject }.not_to change(Token, :count)
      end

      it 'emits no token creation' do
        expect { subject }.not_to emit_security_event('token.api_token.created')
      end
    end
  end

  describe 'on a first validation' do
    include ActiveJob::TestHelper

    it 'creates a main token carrying the scopes of the demande' do
      token = subject.authorization_request.tokens.sole

      expect(token.name).to eq('Jeton principal')
      expect(token.scopes).to eq(subject.authorization_request.scopes)
    end

    it 'emits the token creation by DataPass' do
      expect { subject }.to emit_security_event('token.api_token.created').with(
        details: hash_including(source: 'datapass_webhook')
      )
    end

    it 'exposes the created token id' do
      expect(subject.token_id).to eq(subject.authorization_request.tokens.sole.id)
    end

    it 'sends every contact the validation email, which announces the token' do
      perform_enqueued_jobs(only: ScheduleAuthorizationRequestEmailJob) { subject }

      expect(MailDeliveryJob).to have_been_enqueued.with(
        'APIEntreprise::AuthorizationRequestMailer', 'demande_validee', 'deliver_now', hash_including(args: [hash_including(update: false)])
      )
      mail = APIEntreprise::AuthorizationRequestMailer.demande_validee(authorization_request: subject.authorization_request, to: ['applicant@gouv.fr'], update: false)
      expect(mail.subject).to include('votre jeton API Entreprise est disponible')
    end
  end

  describe 'when DataPass replays the approval' do
    before { described_class.call(datapass_webhook_params.deep_dup) }

    it 'creates no other token and prolongs nothing' do
      token = AuthorizationRequest.sole.tokens.sole

      expect { subject }.not_to(change { [Token.count, token.reload.exp] })
    end

    it 'answers the id of the token already created' do
      expect(subject.token_id).to eq(AuthorizationRequest.sole.tokens.sole.id)
    end
  end

  describe 'when a validated update arrives on a demande whose token expired' do
    before do
      datapass_webhook_params['data']['state'] = 'validated'
      described_class.call(datapass_webhook_params.deep_dup)
      AuthorizationRequest.sole.tokens.sole.update!(exp: 1.day.ago.to_i)
    end

    it 'creates no token: only a first validation does, contacts create the next ones' do
      expect { subject }.not_to change(Token, :count)
    end
  end

  describe 'Brevo adding contacts' do
    include ActiveJob::TestHelper

    it 'adds each contact to the API Entreprise list with its roles' do
      perform_enqueued_jobs(only: UpdateBrevoContactsJob) { subject }

      expect(
        brevo_contact_upsert(
          email: 'applicant@gouv.fr',
          attributes: {
            'PRENOM' => 'Nicolas',
            'NOM' => 'Demandeur',
            'CONTACT_DEMANDEUR' => true,
            'CONTACT_TECHNIQUE' => false,
            'CONTACT_METIER' => false
          },
          list_id: 3
        )
      ).to have_been_made.once

      expect(
        brevo_contact_upsert(
          email: 'metier@gouv.fr',
          attributes: {
            'PRENOM' => 'Jacques',
            'NOM' => 'Metier',
            'CONTACT_DEMANDEUR' => false,
            'CONTACT_TECHNIQUE' => false,
            'CONTACT_METIER' => true
          },
          list_id: 3
        )
      ).to have_been_made.once

      expect(
        brevo_contact_upsert(
          email: 'tech@gouv.fr',
          attributes: {
            'PRENOM' => 'Jean',
            'NOM' => 'Tech',
            'CONTACT_DEMANDEUR' => false,
            'CONTACT_TECHNIQUE' => true,
            'CONTACT_METIER' => false
          },
          list_id: 3
        )
      ).to have_been_made.once
    end
  end

  describe 'when demandeur, contact technique and contact metier are the same' do
    let(:email) { generate(:email) }

    before do
      %w[contact_metier contact_technique].each do |role|
        %w[family_name given_name email].each do |attribute|
          datapass_webhook_params['data']['data']["#{role}_#{attribute}"] = datapass_webhook_params['data']['applicant'][attribute]
        end
      end
    end

    it 'creates one contact metier' do
      expect {
        subject
      }.to change(UserAuthorizationRequestRole.where(role: 'contact_metier'), :count).by(1)
    end
  end

  describe 'when DataPass webhooks of one demande arrive out of order' do
    let(:submitted_webhook) { build(:datapass_webhook_v2, event: 'submit', updated_at: '2026-11-27T14:26:42.300000+01:00', data: build(:datapass_webhook_data_v2, state: 'submitted')) }
    let(:datapass_webhook_params) do
      build(:datapass_webhook_v2, event: 'update', model_id: submitted_webhook['model_id'], updated_at: '2026-11-27T14:26:42.100000+01:00', data: submitted_webhook['data'].merge('state' => 'draft'))
    end

    before { described_class.call(submitted_webhook) }

    it 'keeps the latest state DataPass sent, an older snapshot arriving late being ignored' do
      expect(subject.authorization_request.reload.status).to eq('submitted')
    end

    context 'when the late webhook is an approval' do
      let(:datapass_webhook_params) do
        build(:datapass_webhook_v2, event: 'approve', model_id: submitted_webhook['model_id'], fired_at: Time.zone.parse('2026-11-27T14:26:42+01:00').to_i, updated_at: '2026-11-27T14:26:42.100000+01:00', data: submitted_webhook['data'].merge('state' => 'validated'))
      end

      it 'still records when DataPass approved it' do
        expect(subject.authorization_request.reload.validated_at).to eq(Time.zone.parse('2026-11-27T14:26:42+01:00'))
        expect(subject.authorization_request.status).to eq('submitted')
      end

      it 'keeps a later approval date already recorded' do
        AuthorizationRequest.find_by!(external_id: submitted_webhook['model_id'].to_s).update!(validated_at: Time.zone.parse('2026-12-01T10:00:00+01:00'))

        expect(subject.authorization_request.reload.validated_at).to eq(Time.zone.parse('2026-12-01T10:00:00+01:00'))
      end
    end
  end

  describe 'when the demande comes from an editor delegation request' do
    include ActiveJob::TestHelper

    subject { described_class.call(datapass_webhook_params) }

    let(:editor) { create(:editor, form_uids: []) }
    let(:editor_delegation_request) do
      create(:editor_delegation_request, siret: '21340172201787', editor_delegation_campaign: create(:editor_delegation_campaign, editor:))
    end
    let(:authorization_request) { editor_delegation_request.authorization_request }
    let!(:delegation) { create(:editor_delegation, editor:, authorization_request:, created_via: 'editor_delegation_import') }

    let(:datapass_webhook_params) do
      build(
        :datapass_webhook_v2,
        event:,
        data: build(
          :datapass_webhook_data_v2,
          state:,
          form_uid: 'api-entreprise-marches-publics',
          organization: build(:datapass_webhook_organization_v2, siret: '21340172201787')
        ).merge('metadata' => { 'editor_delegation_request_id' => editor_delegation_request.id })
      )
    end

    before do
      allow(Rails.application).to receive(:config_for).and_call_original
      allow(Rails.application).to receive(:config_for).with('datapass_webhooks_entreprise').and_return(
        Rails.application.config_for('datapass_webhooks_entreprise', env: 'production')
      )
    end

    after { clear_enqueued_jobs }

    context 'when DataPass sends the submission before its id is stored' do
      let(:event) { 'submit' }
      let(:state) { 'submitted' }

      it 'updates the local authorization request, which keeps its delegation' do
        expect { subject }.not_to change(AuthorizationRequest, :count)

        expect(authorization_request.reload.external_id).to eq(datapass_webhook_params['model_id'].to_s)
        expect(authorization_request.status).to eq('submitted')
        expect(delegation.reload.revoked_at).to be_nil
      end

      it 'sends the dedicated mail' do
        subject

        expect(ScheduleAuthorizationRequestEmailJob).to have_been_enqueued.with(authorization_request.id, 'submitted', 'delegation_editeur_demande_recue', anything, anything)
      end
    end

    context 'when DataPass approves the demande' do
      let(:event) { 'approve' }
      let(:state) { 'validated' }

      before { authorization_request.update!(external_id: datapass_webhook_params['model_id']) }

      it 'validates the authorization request without any token, keeping the delegation' do
        expect { subject }.not_to change(Token, :count)

        expect(authorization_request.reload.validated_at).to be_present
        expect(EditorDelegation.active.where(authorization_request:)).to contain_exactly(delegation)
        expect(subject.token_id).to be_nil
      end

      it 'sends the dedicated mail' do
        subject

        expect(ScheduleAuthorizationRequestEmailJob).to have_been_enqueued.with(authorization_request.id, 'validated', 'demande_validee', anything, anything)
      end
    end

    context 'when DataPass refuses the demande' do
      let(:event) { 'refuse' }
      let(:state) { 'refused' }

      before { authorization_request.update!(external_id: datapass_webhook_params['model_id']) }

      it 'archives the authorization request, which revokes the delegation' do
        subject

        expect(authorization_request.reload).to be_archived
        expect(delegation.reload.revoked_at).to be_present
      end

      it 'sends the dedicated mail' do
        subject

        expect(ScheduleAuthorizationRequestEmailJob).to have_been_enqueued.with(authorization_request.id, 'archived', 'delegation_editeur_demande_refusee', anything, anything)
      end
    end
  end
end
