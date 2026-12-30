RSpec.describe Admin::ProviderIncidentNotifications::Create, type: :organizer do
  it 'writes from the team of the API the admin is on' do
    create(:provider_member, provider_uid: 'cnous')
    notification = build(:provider_incident_notification, provider_uid: 'cnous')

    expect { described_class.call(notification:, admin: notification.admin, namespace: 'particulier') }.to have_enqueued_mail(APIParticulier::ProviderIncidentMailer, :notify)
  end

  it 'keeps no trace of a sending that could not be queued' do
    notification = build(:provider_incident_notification)
    create(:provider_member, provider_uid: 'insee')
    allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_later).and_return(false) # rubocop:disable RSpec/AnyInstance

    expect { described_class.call(notification:, admin: notification.admin, namespace: 'entreprise') }.to raise_error(ActiveJob::EnqueueError)

    expect(ProviderIncidentNotification.count).to eq(0)
    expect(AdminActivity.count).to eq(0)
  end
end
