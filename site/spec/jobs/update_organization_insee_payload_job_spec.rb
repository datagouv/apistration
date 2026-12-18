RSpec.describe UpdateOrganizationINSEEPayloadJob do
  subject(:update_organization_insee_payload_job) { described_class.perform_now(organization_id) }

  context 'with invalid organization' do
    let(:organization_id) { 0 }

    it 'does not call the API' do
      expect(INSEESireneAPIClient).not_to receive(:new)

      update_organization_insee_payload_job
    end
  end

  context 'with valid organization' do
    let(:organization_id) { organization.id }

    let(:insee_sirene_api_client) { instance_double(INSEESireneAPIClient, etablissement: insee_sirene_api_etablissement_payload) }
    let(:insee_sirene_api_etablissement_payload) { insee_sirene_api_etablissement_valid_payload(siret: organization.siret) }

    before do
      allow(INSEESireneAPIClient).to receive(:new).and_return(insee_sirene_api_client)
    end

    context 'when organization has been recently updated for his INSEE payload' do
      let(:organization) { create(:organization, last_insee_payload_updated_at: 1.hour.ago) }

      it 'does not call the API' do
        expect(insee_sirene_api_client).not_to receive(:etablissement)

        update_organization_insee_payload_job
      end
    end

    context 'when organization has not been recently updated for his INSEE payload' do
      let(:organization) { create(:organization, last_insee_payload_updated_at: 42.days.ago) }

      context 'when INSEE authentication is temporarily unavailable' do
        before do
          allow(insee_sirene_api_client).to receive(:etablissement)
            .and_raise(INSEEAPIAuthentication::TemporaryError)
        end

        it 'retries later instead of losing the payload' do
          expect { described_class.perform_now(organization_id) }
            .to have_enqueued_job(described_class).with(organization_id)
        end
      end

      [
        INSEEAPIAuthentication::AuthenticationError,
        Faraday::UnauthorizedError
      ].each do |refusal|
        context "when INSEE refuses the authentication (#{refusal})" do
          before do
            allow(insee_sirene_api_client).to receive(:etablissement).and_raise(refusal)
          end

          it 'fails at once instead of spending more password attempts on INSEE' do
            expect { perform_with_retries(described_class, organization_id) }.to raise_error(refusal)

            expect(insee_sirene_api_client).to have_received(:etablissement).once
          end
        end
      end

      context 'when INSEE answers something else than a JSON payload' do
        before do
          allow(insee_sirene_api_client).to receive(:etablissement)
            .and_raise(INSEESireneAPIClient::InvalidPayloadError)
        end

        it 'retries later' do
          expect { described_class.perform_now(organization_id) }
            .to have_enqueued_job(described_class).with(organization_id)
        end

        it 'does not touch the organization' do
          expect { described_class.perform_now(organization_id) }
            .not_to(change { organization.reload.attributes })
        end
      end

      it 'calls the API' do
        expect(insee_sirene_api_client).to receive(:etablissement).with(siret: organization.siret)

        update_organization_insee_payload_job
      end

      it 'updates the organization with the payload' do
        update_organization_insee_payload_job

        expect(organization.reload.insee_payload).to eq(insee_sirene_api_etablissement_payload)
      end

      it "updates the organization's last INSEE payload updated at with the current time" do
        update_organization_insee_payload_job

        expect(organization.reload.last_insee_payload_updated_at).to be_within(1.second).of(Time.current)
      end
    end
  end

  context 'when INSEE does not know the SIRET' do
    let(:organization) { create(:organization, siret: '21750001600019', insee_payload: { 'etablissement' => { 'siret' => '21750001600019' } }, last_insee_payload_updated_at: 42.days.ago) }

    before { stub_insee_sirene_etablissement(organization.siret, status: 404, payload: insee_sirene_api_not_found_payload) }

    it 'remembers it, keeping the last payload other features read' do
      described_class.perform_now(organization.id)

      expect(organization.reload).to have_attributes(insee_not_found: true, insee_payload: { 'etablissement' => { 'siret' => '21750001600019' } })
      expect(organization.last_insee_payload_updated_at).to be_within(1.second).of(Time.current)
    end
  end
end
