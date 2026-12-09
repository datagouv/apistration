# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DatapassWebhook::V2::APIParticulierDemarcheNumerique, type: :interactor do
  subject { described_class.call(datapass_webhook_params) }

  let(:datapass_webhook_params) do
    params = build(:datapass_webhook_v2, event: 'approve')

    %w[family_name given_name email phone_number job_title].each do |attribute|
      params['data']['data'].delete "contact_metier_#{attribute}"
    end

    params['data']['data']['scopes'] = ['cnaf_quotient_familial']

    params
  end

  before do
    stub_brevo_contacts_upsert
  end

  it_behaves_like 'datapass webhooks', 'v2'

  it 'creates an authorization request with particulier api' do
    expect(subject.authorization_request.api).to eq('particulier')
  end

  describe 'Brevo adding contacts' do
    include ActiveJob::TestHelper

    it 'adds contacts to the API Particulier list' do
      perform_enqueued_jobs(only: UpdateBrevoContactsJob) { subject }

      expect(
        a_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL).with(body: hash_including(listIds: [4]))
      ).to have_been_made.at_least_once
    end
  end

  it 'creates a token carrying the scopes of the demande' do
    expect(subject.token.scopes).to eq(['cnaf_quotient_familial'])
    expect(subject.token.api).to eq('particulier')
  end

  it 'emits the creation of the token by DataPass' do
    expect { subject }.to emit_security_event('token.api_token.created').with(
      target: { type: 'token', id: kind_of(String), datapass_id: datapass_webhook_params['model_id'].to_s },
      details: hash_including(source: 'datapass_webhook', scopes: ['cnaf_quotient_familial'])
    )
  end

  it 'schedules only the token available email, to every contact' do
    expect { subject }.to have_enqueued_job(ScheduleAuthorizationRequestEmailJob).exactly(:once).with(
      anything,
      anything,
      'jeton_disponible',
      hash_including(to: match_array(%w[applicant@gouv.fr tech@gouv.fr]))
    )
  end

  context 'when the approval is replayed on a demande that already has its token' do
    before { described_class.call(datapass_webhook_params.deep_dup) }

    it 'creates no other token' do
      expect { subject }.not_to(change(Token, :count))
    end

    it 'emits no token creation' do
      expect { subject }.not_to emit_security_event('token.api_token.created')
    end

    it 'schedules no email' do
      expect { subject }.not_to have_enqueued_job(ScheduleAuthorizationRequestEmailJob)
    end
  end

  context 'when DataPass replays a first validation whose token could not be created' do
    before do
      datapass_webhook_params['data']['state'] = 'validated'
      allow(ScheduleAuthorizationRequestEmailJob).to receive(:perform_later).and_raise(ActiveRecord::ConnectionTimeoutError)
      begin
        described_class.call(datapass_webhook_params.deep_dup)
      rescue ActiveRecord::ConnectionTimeoutError
        nil
      end
      allow(ScheduleAuthorizationRequestEmailJob).to receive(:perform_later).and_call_original
    end

    it 'creates the token and schedules its email on the replay' do
      expect { subject }.to change(Token, :count).by(1)
        .and have_enqueued_job(ScheduleAuthorizationRequestEmailJob).with(anything, anything, 'jeton_disponible', anything)
    end
  end

  it 'does not schedule a formulaire qf resources job' do
    expect { subject }.not_to have_enqueued_job(CreateFormulaireQFResourcesJob)
  end

  it 'does not notify reporters' do
    expect(APIParticulier::ReportersMailer).not_to receive(:with)

    subject
  end
end
