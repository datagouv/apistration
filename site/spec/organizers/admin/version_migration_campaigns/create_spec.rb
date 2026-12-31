RSpec.describe Admin::VersionMigrationCampaigns::Create, type: :organizer do
  include VersionMigrationHelpers

  let(:versions) { EndpointVersions.find('entreprise', 'insee/etablissements') }
  let(:campaign) { build(:version_migration_campaign, admin: create(:user, :admin)) }
  let(:selection) do
    authorization_request = habilitation('101', technique: 'dsi@ville.fr')
    calls = { authorization_request.id => { 'insee/etablissements_v3' => VersionMigration::Usage::Calls.new(total: 3, last_at: 1.day.ago, editor_ids: [nil]) } }

    VersionMigration::Selection.new(VersionMigration::Callers.new('entreprise', versions, calls), targets: ['habilitations-sans-editeur'], excluded: [])
  end

  def send_campaign(campaign)
    described_class.call(campaign:, selection:, reviewed_digest: selection.digest, admin: campaign.admin, namespace: 'entreprise')
  end

  def with_queue_in_database
    previous = ActionMailer::MailDeliveryJob.queue_adapter
    ActionMailer::MailDeliveryJob.queue_adapter = :good_job
    yield
  ensure
    ActionMailer::MailDeliveryJob.queue_adapter = previous
  end

  it 'keeps no trace of a sending that could not be queued' do
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_return(false) # rubocop:disable RSpec/AnyInstance

    expect { send_campaign(campaign) }.to raise_error(ActiveJob::EnqueueError)

    expect(VersionMigrationCampaign.count).to eq(0)
  end

  it 'takes the queued emails back when the sending fails afterwards' do
    allow(AdminActivity).to receive(:create!).and_raise(ActiveRecord::RecordInvalid)

    with_queue_in_database do
      expect { send_campaign(campaign) }.to raise_error(ActiveRecord::RecordInvalid)
    end

    expect([VersionMigrationCampaign, VersionMigrationNotification, GoodJob::Job].sum(&:count)).to eq(0)
  end

  it 'keeps the history of a request deleted afterwards, as the mail showed it' do
    send_campaign(campaign)
    deleted = AuthorizationRequest.find_by!(external_id: '101').destroy!

    expect(campaign.reload.notifications.sole).to have_attributes(authorization_request: nil, authorization_request_id: deleted.id, reference: 'Habilitation DataPass n° 101')
  end

  it 'refuses a second email reviewed before the first one was sent' do
    expect(send_campaign(campaign)).to be_success

    expect(send_campaign(build(:version_migration_campaign, admin: campaign.admin))).to be_failure
    expect(VersionMigrationCampaign.count).to eq(1)
  end
end
