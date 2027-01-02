RSpec.describe 'Admin: dashboard', app: :api_entreprise do
  include ActionView::RecordIdentifier

  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, :full) }
  let!(:user_request) { create(:allowed_ips_change_request, target: editor, allowed_ips: ['1.2.3.4', '203.0.113.9']) }

  before { login_as(admin) }

  it 'shows on the main page of the admin the pending requests with their before and after' do
    visit '/admin'

    within("##{dom_id(user_request)}") do
      expect(page).to have_text(editor.name)
      expect(page).to have_text(user_request.requester.email)
      expect(page).to have_text('Retirées : − 5.6.7.8')
      expect(page).to have_text('Ajoutées : + 203.0.113.9')
      expect(page).to have_text('1 inchangée 1.2.3.4')
    end
  end

  it 'leaves out the requests of the other API and those already handled' do
    create(:allowed_ips_change_request, target: create(:editor), api: 'particulier')
    user_request.update!(status: 'replaced')

    visit '/admin'

    expect(page).to have_text('Aucune demande en attente')
  end

  it 'warns that a first list on a habilitation replaces the IPs of its delegated editor' do
    delegated = create(:allowed_ips_change_request, :on_authorization_request)
    create(:editor_delegation, authorization_request: delegated.target, editor: create(:editor, name: 'Delegated', allowed_ips: ['198.51.100.4']))

    visit '/admin'

    within("##{dom_id(delegated)}") { expect(page).to have_text('limités aux adresses de l\'éditeur délégué Delegated (198.51.100.4)') }
  end

  it 'warns that the very first list replaces the country check, and only then' do
    first = create(:allowed_ips_change_request, :on_authorization_request)

    visit '/admin'

    within("##{dom_id(first)}") { expect(page).to have_text('là où le contrôle du pays s\'applique, elle le remplacera') }
    within("##{dom_id(user_request)}") { expect(page).to have_no_text('contrôle du pays') }

    create(:authorization_request_security_settings, authorization_request: first.target, allowed_ips: [], allow_foreign_ips: true)
    visit '/admin'

    within("##{dom_id(first)}") { expect(page).to have_no_text('contrôle du pays') }
  end

  it 'is closed to a user who is not an admin' do
    login_as(create(:user))
    page.driver.post(accept_admin_user_request_path(user_request))
    page.driver.post(refuse_admin_user_request_path(user_request), refusal_reason: 'Non')

    expect(user_request.reload).to be_pending
    visit '/admin'
    expect(page).to have_current_path(root_path)
  end

  describe 'accepting' do
    subject(:accept) do
      visit '/admin'
      click_on 'Accepter', match: :first
    end

    it 'applies the new IPs of the editor, with the journal and the CISRT event of a change by hand' do
      expect { accept }.to emit_security_event('access.editor_config.changed')

      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '203.0.113.9'])
      expect(user_request.reload).to have_attributes(status: 'accepted', reviewer: admin)
      expect(AdminActivity.where(entity: editor, admin:).pluck(:name)).to contain_exactly('editor_updated', 'user_request_accepted')
    end

    it 'applies the new IPs of a habilitation without touching its other security settings' do
      authorization_request = create(:authorization_request, :validated)
      others = { rate_limit_per_minute: 30, accept_same_siren_recipients: true, allow_foreign_ips: true }
      create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.1'], **others)
      user_request.update!(status: 'replaced')
      create(:allowed_ips_change_request, :on_authorization_request, target: authorization_request, allowed_ips: ['203.0.113.9'])

      expect { accept }.to emit_security_event('access.authorization_request_security.changed')

      expect(authorization_request.reload.security_settings).to have_attributes(allowed_ips: ['203.0.113.9'], **others)
    end

    it 'never overwrites IPs changed since the request was filed' do
      visit '/admin'
      editor.update!(allowed_ips: ['9.9.9.9'])
      click_on 'Accepter', match: :first

      expect(page).to have_text('Les adresses IP ont changé depuis le dépôt de la demande')
      expect(page).to have_no_button(/Accepter/)
      expect(editor.reload.allowed_ips).to eq(['9.9.9.9'])
      expect(user_request.reload).to be_pending
      expect(AdminActivity.count).to eq(0)
    end

    it 'does not apply a request whose requester left the editor since' do
      visit '/admin'
      user_request.requester.update!(editor: nil)
      click_on 'Accepter', match: :first

      expect(page).to have_text("Le demandeur n'a plus le droit de faire cette demande")
      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '5.6.7.8'])
      expect(user_request.reload).to be_pending
    end

    it 'does not apply a request whose requester is no longer a contact of the habilitation' do
      user_request.update!(status: 'replaced')
      former = create(:allowed_ips_change_request, :on_authorization_request)
      visit '/admin'
      former.target.user_authorization_request_roles.where(user: former.requester).delete_all
      click_on 'Accepter', match: :first

      expect(page).to have_text("Le demandeur n'a plus le droit de faire cette demande")
      expect(former.target.reload.allowed_ip_ranges).to be_empty
      expect(former.reload).to be_pending
    end

    it 'leaves the request pending, with no trace, when the change itself is refused' do
      user_request.update_column(:after, { 'allowed_ips' => ['10.0.0.1'] })
      accept

      expect(page).to have_css('.fr-alert--error', text: '10.0.0.1')
      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '5.6.7.8'])
      expect(user_request.reload).to have_attributes(status: 'pending', reviewer: nil)
      expect(AdminActivity.count).to eq(0)
    end

    it 'does not apply a request on a habilitation suspended since' do
      user_request.update!(status: 'replaced')
      suspended = create(:allowed_ips_change_request, :on_authorization_request)
      visit '/admin'
      suspended.target.update!(suspended_at: Time.zone.now)
      click_on 'Accepter', match: :first

      expect(suspended.target.reload.allowed_ip_ranges).to be_empty
      expect(suspended.reload).to be_pending
    end

    it 'does not apply a request replaced while the admin was reading it' do
      visit '/admin'
      user_request.update!(status: 'replaced')
      click_on 'Accepter', match: :first

      expect(page).to have_text('Cette demande a déjà été traitée ou remplacée')
      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '5.6.7.8'])
    end
  end

  describe 'refusing' do
    before { visit '/admin' }

    it 'keeps the IPs in force and records the reason and the admin' do
      fill_in 'Motif du refus éditeur UMAD Editor', with: 'Adresse inconnue'
      click_on 'Confirmer le refus', match: :first

      expect(user_request.reload).to have_attributes(status: 'refused', refusal_reason: 'Adresse inconnue', reviewer: admin)
      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '5.6.7.8'])
      expect(AdminActivity.last).to have_attributes(name: 'user_request_refused', entity: editor, admin:)
    end

    it 'does not refuse a request accepted meanwhile from another tab' do
      user_request.update!(status: 'accepted')
      fill_in 'Motif du refus éditeur UMAD Editor', with: 'Adresse inconnue'
      click_on 'Confirmer le refus', match: :first

      expect(page).to have_text('Cette demande a déjà été traitée ou remplacée')
      expect(user_request.reload).to have_attributes(status: 'accepted', refusal_reason: nil)
    end

    it 'requires a reason' do
      click_on 'Confirmer le refus', match: :first

      expect(user_request.reload).to be_pending
      expect(page).to have_text('Motif du refus doit être rempli(e)')
    end
  end
end
