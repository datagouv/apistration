require 'rails_helper'

RSpec.describe 'datapass webhook trigger mails', type: :request do
  include ActiveJob::TestHelper

  let(:datapass_webhook_params) { build(:datapass_webhook, event: 'approve') }

  let(:headers) do
    {
      'Host' => 'entreprise.api.whatever.com'
    }
  end

  describe 'on API Entreprise', app: :api_entreprise do
    subject do
      post api_datapass_api_entreprise_webhook_path, params: datapass_webhook_params, headers:
    end

    let(:email) { ActionMailer::Base.deliveries.last }
    let(:demandeur) do
      datapass_webhook_params['data']['pass']['team_members'].find { |team_member| team_member['job'] == 'Demandeur' }
    end

    before do
      allow_any_instance_of(HubSignature).to receive(:valid?).and_return(true) # rubocop:todo RSpec/AnyInstance

      stub_brevo_contacts_upsert
      allow(UpdateOrganizationINSEEPayloadJob).to receive(:perform_later)
    end

    it { is_expected.to eq(200) }

    it 'delivers a single validation email to every contact' do
      perform_enqueued_jobs do
        expect { subject }.to change { ActionMailer::Base.deliveries.count }.by(1)
        contacts = datapass_webhook_params['data']['pass']['team_members'].select { |member| %w[demandeur responsable_technique contact_metier].include?(member['type']) }
        expect(email.to).to match_array(contacts.pluck('email'))
      end
    end

    context 'when Brevo times out' do
      before do
        stub_request(:post, BrevoAPIMocks::BREVO_CONTACTS_URL).to_raise(Net::ReadTimeout)
      end

      it 'succeeds and still schedules the emails of the authorization request' do
        expect { subject }.to have_enqueued_job(ScheduleAuthorizationRequestEmailJob)

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
