RSpec.describe 'Admin: notifications of the user requests' do
  include ActiveJob::TestHelper

  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, :full) }

  before { ActionMailer::Base.deliveries.clear }

  def set_notifications(user, enabled:)
    login_as(user)
    open_notifications
    enabled ? check('user_request_subscribed') : uncheck('user_request_subscribed')
    within('details', text: 'Emails') { click_on 'Enregistrer' }
  end

  def open_notifications
    visit '/admin'
    find('summary', text: 'Emails').click
  end

  def file_request(api)
    user_request = build(:allowed_ips_change_request, target: editor, api:, requester: create(:user, editor:), allowed_ips: ['203.0.113.9'])

    expect(UserRequest::Submit.call(user_request:)).to be_success
  end

  def recipients_by_email = ActionMailer::Base.deliveries.map(&:to)

  shared_examples 'notifications of an API' do |api|
    it 'sends no email as long as the admin has not checked the box, unchecked by default' do
      login_as(admin)
      open_notifications
      expect(page).to have_unchecked_field('user_request_subscribed')

      perform_enqueued_jobs { file_request(api) }

      expect(recipients_by_email).to be_empty
    end

    it 'emails the admins who checked the box, and only them, with a link to the request on the admin main page' do
      create(:user, :admin)
      other_subscriber = create(:user, :admin)
      set_notifications(other_subscriber, enabled: true)
      set_notifications(admin, enabled: true)
      expect(page).to have_css('summary', text: 'Emails : activés')

      perform_enqueued_jobs { file_request(api) }

      expect(recipients_by_email).to contain_exactly([admin.email], [other_subscriber.email])
      expect(ActionMailer::Base.deliveries.last.text_part.decoded).to include(editor.name).and match(%r{http://#{api}\.api\.localtest\.me(:\d+)?/admin/accueil##{ActionView::RecordIdentifier.dom_id(UserRequest.sole)}$})
    end

    it 'does not email an admin for the requests of the other API' do
      set_notifications(admin, enabled: true)

      perform_enqueued_jobs { file_request((%w[entreprise particulier] - [api]).first) }

      expect(recipients_by_email).to be_empty
    end
  end

  describe 'on API Entreprise', app: :api_entreprise do
    it_behaves_like 'notifications of an API', 'entreprise'

    it 'stops as soon as the box is unchecked, even for an email already queued' do
      set_notifications(admin, enabled: true)
      file_request('entreprise')
      set_notifications(admin, enabled: false)

      perform_enqueued_jobs

      expect(recipients_by_email).to be_empty
      expect(enqueued_jobs).to be_empty
    end

    it 'sends a single email to an admin subscribed on both APIs' do
      %w[entreprise particulier].each { |api| UserRequestSubscription.create!(user: admin, api:) }

      perform_enqueued_jobs { file_request('entreprise') }

      expect(recipients_by_email).to eq([[admin.email]])
    end

    it 'does not announce a request cancelled before the email leaves' do
      set_notifications(admin, enabled: true)
      file_request('entreprise')
      UserRequest.sole.withdraw

      perform_enqueued_jobs

      expect(recipients_by_email).to be_empty
      expect(enqueued_jobs).to be_empty
    end

    it 'does not email a subscribed user who is no longer an admin when the email leaves' do
      set_notifications(admin, enabled: true)
      file_request('entreprise')
      admin.update!(email: 'former-admin@example.org')

      perform_enqueued_jobs

      expect(recipients_by_email).to be_empty
      expect(enqueued_jobs).to be_empty
    end

    it 'keeps each change of the setting in the journal' do
      set_notifications(admin, enabled: true)
      set_notifications(admin, enabled: false)

      expect(AdminActivity.where(name: 'user_request_subscription_updated', admin:, entity: admin).order(:created_at).pluck(:before_attributes, :after_attributes))
        .to eq([[{ 'subscribed' => false }, { 'subscribed' => true }], [{ 'subscribed' => true }, { 'subscribed' => false }]])
    end

    it 'sets the notifications of the admin, not of the user they impersonate' do
      user = create(:user)
      login_as(admin)
      page.driver.post(impersonate_admin_user_path(user))
      open_notifications
      check 'user_request_subscribed'
      within('details', text: 'Emails') { click_on 'Enregistrer' }

      expect(page).to have_css('summary', text: 'Emails : activés')
      expect(UserRequestSubscription.pluck(:user_id)).to eq([admin.id])
    end

    it 'is closed to a user who is not an admin' do
      login_as(create(:user))
      page.driver.submit(:patch, admin_user_request_subscription_path, subscribed: '1')

      expect(UserRequestSubscription.count).to eq(0)
    end
  end

  describe 'on API Particulier', app: :api_particulier do
    it_behaves_like 'notifications of an API', 'particulier'
  end
end
