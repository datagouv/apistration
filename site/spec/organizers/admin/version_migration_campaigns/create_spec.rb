RSpec.describe Admin::VersionMigrationCampaigns::Create, type: :organizer do
  include VersionMigrationHelpers

  let(:versions) { EndpointVersions.find('entreprise', 'insee/etablissements') }
  let(:campaign) { build(:version_migration_campaign, admin: create(:user, :admin)) }
  let(:selection) do
    authorization_request = habilitation('101', technique: 'dsi@ville.fr')
    calls = { authorization_request.id => { 'insee/etablissements_v3' => VersionMigration::Usage::Calls.new(total: 3, last_at: 1.day.ago) } }

    VersionMigration::Selection.new(VersionMigration::Audience.new('entreprise', versions, calls), targets: ['habilitations-sans-editeur'], excluded: [])
  end

  def send_campaign(campaign)
    described_class.call(campaign:, selection:, reviewed_digest: selection.digest, admin: campaign.admin, namespace: 'entreprise')
  end

  it 'keeps no trace of a sending that could not be queued' do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_return(false) # rubocop:disable RSpec/AnyInstance

    expect { send_campaign(campaign) }.to raise_error(ActiveJob::EnqueueError)

    expect([VersionMigrationCampaign, VersionMigrationNotification, AdminActivity].sum(&:count)).to eq(0)
  end

  it 'refuses a second email reviewed before the first one was sent' do
    expect(send_campaign(campaign)).to be_success

    expect(send_campaign(build(:version_migration_campaign, admin: campaign.admin))).to be_failure
    expect(VersionMigrationCampaign.count).to eq(1)
  end
end
