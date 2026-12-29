# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ScheduleAuthorizationRequestEmailJob do
  include ActiveJob::TestHelper

  describe '#perform' do
    subject do
      described_class.perform_now(
        authorization_request_id,
        authorization_request_status,
        template_name,
        recipients
      )
    end

    let(:authorization_request_id) { authorization_request.id }
    let(:authorization_request_status) { 'draft' }
    let(:template_name) { 'demande_recue' }

    let(:authorization_request) { create(:authorization_request, :with_demandeur, status: authorization_request_status) }
    let(:to_user) { create(:user, :with_full_name) }

    let(:recipients) do
      {
        to: [to_user.email],
        cc: nil
      }
    end

    before do
      allow(APIEntreprise::AuthorizationRequestMailer).to receive(:demande_recue).and_call_original
    end

    context 'when authorization request does not exist' do
      let(:authorization_request_id) { 'invalid' }

      it 'does not call mailer' do
        expect(APIEntreprise::AuthorizationRequestMailer).not_to receive(:demande_recue)

        subject
      end
    end

    context 'when current authorization request status is different from authorization_request_status' do
      before do
        authorization_request.update!(
          status: 'validated'
        )
      end

      it 'does not call mailer' do
        expect(APIEntreprise::AuthorizationRequestMailer).not_to receive(:demande_recue)

        subject
      end
    end

    context 'when current authorization request status did not changed but has the old nomenclature' do
      before do
        authorization_request.update!(
          status: 'pending'
        )
      end

      it 'calls mailer with valid template name' do
        expect(APIEntreprise::AuthorizationRequestMailer).to receive(:demande_recue)

        subject
      end

      it 'delivers email' do
        expect {
          perform_enqueued_jobs do
            subject
          end
        }.to change { ActionMailer::Base.deliveries.count }.by(1)
      end
    end

    context 'when current authorization request status did not change' do
      it 'calls mailer with valid template name' do
        expect(APIEntreprise::AuthorizationRequestMailer).to receive(:demande_recue)

        subject
      end

      it 'delivers email' do
        expect {
          perform_enqueued_jobs do
            subject
          end
        }.to change { ActionMailer::Base.deliveries.count }.by(1)
      end
    end

    context 'when a revoked authorization request without demandeur is refused' do
      let(:authorization_request) { create(:authorization_request, api: 'particulier', status: authorization_request_status) }
      let(:authorization_request_status) { 'revoked' }
      let(:template_name) { 'embarquement_demande_refusee' }
      let(:recipients) { { to: [] } }

      it 'sends no email and does not fail' do
        expect {
          perform_enqueued_jobs { subject }
        }.not_to change { ActionMailer::Base.deliveries.count }
      end
    end

    context 'when the job was enqueued before the switch with a removed template' do
      let(:authorization_request_status) { 'validated' }

      before { allow(APIEntreprise::AuthorizationRequestMailer).to receive(:demande_validee).and_call_original }

      context 'with a former validation variant' do
        let(:template_name) { 'embarquement_valide_to_demandeur_seulement' }

        it 'sends the validation mail' do
          subject

          expect(APIEntreprise::AuthorizationRequestMailer).to have_received(:demande_validee).with(hash_including(update: false))
        end
      end

      context 'with a former update variant' do
        let(:template_name) { 'update_demande_recue' }

        it 'sends the base mail with the update flag' do
          subject

          expect(APIEntreprise::AuthorizationRequestMailer).to have_received(:demande_recue).with(hash_including(update: true))
        end
      end
    end
  end
end
