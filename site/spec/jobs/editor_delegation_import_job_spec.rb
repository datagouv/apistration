RSpec.describe EditorDelegationImportJob do
  subject(:perform) { described_class.perform_now(campaign.id, blob.id, admin.id, 'particulier', campaign.import_token) }

  let(:admin) { create(:user, :admin) }
  let(:campaign) { create(:editor_delegation_campaign).tap(&:start_import!) }
  let(:blob) { ActiveStorage::Blob.create_and_upload!(io: StringIO.new(csv), filename: 'etablissements.csv', content_type: 'text/csv') }
  let(:csv) { "siret;contact_email\n21750001600019;directrice@creche.fr\n21750001600018;autre@creche.fr\n" }

  before do
    stub_datapass_referential
    stub_insee_sirene_open_etablissements
  end

  it 'imports the file, keeps the report on the campaign and frees it for the next import' do
    perform

    expect(campaign.editor_delegation_requests.pluck(:siret)).to eq(['21750001600019'])
    expect(campaign.reload).to have_attributes(import_started_at: nil, last_import_report: hash_including('created' => 1, 'discarded' => 1, 'failed' => []))
    expect(ActiveStorage::PurgeJob).to have_been_enqueued.with(blob)
  end

  it 'records the import as an admin activity of the admin who confirmed it' do
    perform

    expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_imported', admin:, entity: campaign)
  end

  it 'reports the delegations of the import in the telex of the API it was started from' do
    perform

    expect(TelexEntry.sole).to have_attributes(event_name: 'delegation.editor.granted', author_email: admin.email, namespace: 'particulier')
  end

  context 'when the job belongs to an earlier import of the campaign, retried by hand after a new one started' do
    subject(:perform) { described_class.perform_now(campaign.id, blob.id, admin.id, 'particulier', 1.day.ago.iso8601(6)) }

    it 'neither imports its file nor frees the running import' do
      expect { perform }.not_to(change { campaign.reload.import_started_at })

      expect(EditorDelegationRequest.count).to eq(0)
    end
  end

  context 'when INSEE throttles the calls' do
    before { stub_insee_sirene_etablissement('21750001600019', status: 429, payload: {}) }

    it 'keeps the campaign claimed and retries later, without creating anything unverified' do
      expect { perform }.to have_enqueued_job(described_class)

      expect(campaign.reload.import_started_at).to be_present
      expect(EditorDelegationRequest.count).to eq(0)
    end
  end

  context 'when the file is gone from the storage' do
    before { blob.service.delete(blob.key) }

    it 'frees the campaign and keeps the error as the report, instead of locking it until the lock expires' do
      perform

      expect(campaign.reload.import_started_at).to be_nil
      expect(campaign.last_import_report).to include('error')
    end
  end
end
