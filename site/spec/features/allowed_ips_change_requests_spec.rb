RSpec.describe 'Allowed IPs change requests' do
  let(:last_request) { UserRequest.order(:created_at).last }

  def submit_ips(text)
    fill_in 'Liste complète des adresses IP souhaitées', with: text
    click_on 'Envoyer la demande'
  end

  shared_examples 'a contact asking for new IPs on their habilitation' do |api|
    let(:user) { create(:user) }
    let(:authorization_request) { create(:authorization_request, :validated, :with_roles, api:, roles: ['contact_technique'], user:) }

    before do
      create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.1', '203.0.0.0/16'])
      login_as(user)
      visit authorization_request_path(id: authorization_request.id)
      click_on 'Demander une modification des adresses IP'
    end

    it 'files the request with its before and after, and leaves the IPs in force until an admin accepts' do
      submit_ips("203.0.0.0/16\n203.0.113.9")

      expect(page).to have_text('Modification des adresses IP en attente')
      expect(last_request).to have_attributes(target: authorization_request, requester: user, api:, status: 'pending',
        before: { 'allowed_ips' => ['203.0.113.1', '203.0.0.0/16'] }, after: { 'allowed_ips' => ['203.0.0.0/16', '203.0.113.9'] })
      expect(authorization_request.reload.allowed_ip_ranges).to eq(['203.0.113.1', '203.0.0.0/16'])
    end

    it 'refuses a list the rules on allowed IPs forbid' do
      submit_ips("10.0.0.1\n198.51.0.0/16\n2001:db8::1\nserveur")

      expect(page).to have_text('contient une plage privée ou réservée : 10.0.0.1')
      expect(page).to have_text('contient une plage trop large (préfixe minimum : /24) : 198.51.0.0/16')
      expect(page).to have_text('contient une adresse IPv6 (2001:db8::1)')
      expect(page).to have_text('contient une entrée invalide : serveur')
      expect(UserRequest.count).to eq(0)
    end

    it 'refuses an empty list, a list of more than 10 entries and an unchanged one' do
      submit_ips('')
      expect(page).to have_text('doit être rempli(e)')
      submit_ips(' , ,')
      expect(page).to have_text('doit être rempli(e)')
      submit_ips((1..11).map { |n| "198.51.100.#{n}" }.join("\n"))
      expect(page).to have_text('ne peut pas contenir plus de 10 entrées')
      submit_ips("203.0.0.7/16\n203.0.113.1/32")
      expect(page).to have_text('sont déjà celles en vigueur')

      expect(UserRequest.count).to eq(0)
    end

    it 'withdraws the pending request when the user cancels it' do
      submit_ips('203.0.113.9')
      click_on 'Demander une modification des adresses IP'
      click_on 'Annuler la demande en attente'

      expect(page).to have_text('Demande annulée')
      expect(last_request.status).to eq('withdrawn')
      expect(page).to have_no_text('Modification des adresses IP en attente')
    end

    it 'does not cancel the request which replaced the one the user was looking at' do
      submit_ips('203.0.113.9')
      click_on 'Demander une modification des adresses IP'
      UserRequest.sole.update!(status: 'replaced')
      newer = create(:allowed_ips_change_request, target: authorization_request, requester: user, api:, allowed_ips: ['203.0.113.8'])
      click_on 'Annuler la demande en attente'

      expect(page).to have_text("Cette demande n'est plus en attente")
      expect(newer.reload).to be_pending
    end

    it 'starts again from the IPs in force when they changed since the pending request' do
      submit_ips('203.0.113.9')
      authorization_request.security_settings.update!(allowed_ips: ['203.0.113.50'])
      click_on 'Demander une modification des adresses IP'

      expect(page).to have_field('Liste complète des adresses IP souhaitées', with: '203.0.113.50')
    end

    it 'lets a habilitation granted more than 10 entries swap one, not add one' do
      granted = (1..12).map { |n| "198.51.100.#{n}" }
      authorization_request.security_settings.update_column(:allowed_ips, granted)
      submit_ips([*granted, '203.0.113.9'].join("\n"))
      expect(page).to have_text('ne peut pas contenir plus de 12 entrées')

      submit_ips([*granted.drop(1), '203.0.113.9'].join("\n"))
      expect(last_request.after['allowed_ips']).to eq([*granted.drop(1), '203.0.113.9'])
    end

    it 'refuses to keep an old IPv6 entry, which an admin could not accept' do
      authorization_request.security_settings.update_column(:allowed_ips, ['2001:db8::1'])
      submit_ips("2001:db8::1\n203.0.113.9")

      expect(page).to have_text('contient une adresse IPv6 (2001:db8::1)')
    end

    it 'replaces the pending request by the new one' do
      submit_ips('203.0.113.9')
      click_on 'Demander une modification des adresses IP'
      expect(page).to have_field('Liste complète des adresses IP souhaitées', with: '203.0.113.9')
      submit_ips('203.0.113.8')

      expect(UserRequest.order(:created_at).pluck(:status)).to eq(%w[replaced pending])
      expect(last_request.after).to eq('allowed_ips' => ['203.0.113.8'])
    end
  end

  describe 'on API Entreprise', app: :api_entreprise do
    it_behaves_like 'a contact asking for new IPs on their habilitation', 'entreprise'

    it 'is closed to a user who is not a contact of the habilitation' do
      other = create(:authorization_request, :validated, :with_demandeur, api: 'entreprise')
      login_as(create(:user))

      page.driver.post(authorization_request_allowed_ips_change_request_path(authorization_request_id: other.id), user_request: { allowed_ips_text: '203.0.113.9' })

      expect(UserRequest.count).to eq(0)
    end

    it 'is closed on a suspended habilitation, whose contacts may be compromised' do
      user = create(:user)
      suspended = create(:authorization_request, :validated, :with_roles, api: 'entreprise', roles: ['demandeur'], user:, suspended_at: 1.hour.ago)
      login_as(user)

      visit authorization_request_path(id: suspended.id)
      expect(page).to have_text('Habilitation suspendue par mesure de sécurité')
      expect(page).to have_no_link('Demander une modification des adresses IP')

      page.driver.post(authorization_request_allowed_ips_change_request_path(authorization_request_id: suspended.id), user_request: { allowed_ips_text: '203.0.113.9' })
      expect(UserRequest.count).to eq(0)
    end

    it 'cannot be filed by an admin logged in as the user' do
      user = create(:user, editor: create(:editor, :full))
      login_as(create(:user, :admin))
      page.driver.post(impersonate_admin_user_path(user))

      visit new_editor_allowed_ips_change_request_path
      expect(page).to have_text("Une demande ne peut pas être déposée au nom d'un usager")

      page.driver.post(editor_allowed_ips_change_request_path, user_request: { allowed_ips_text: '203.0.113.9' })
      expect(UserRequest.count).to eq(0)
    end

    it 'does not let a member of an editor cancel the request of another editor' do
      other = create(:allowed_ips_change_request, target: create(:editor))
      login_as(create(:user, editor: create(:editor, :full)))
      page.driver.submit(:delete, editor_allowed_ips_change_request_path, user_request_id: other.id)

      expect(other.reload).to be_pending
    end

    it 'tells a member of an editor how to change address without cutting the tokens which have their own IPs' do
      login_as(create(:user, editor: create(:editor, :full)))
      visit new_editor_allowed_ips_change_request_path

      expect(all('main ol li').map(&:text)).to match([/l'ancienne adresse et la nouvelle ensemble/, /ajoutez la nouvelle à vos jetons éditeur.*vos clients/, /retirez l'ancienne de vos jetons, puis demandez son retrait/])
    end

    it 'lets a member of an editor ask for new IPs, then shows them the refusal and its reason' do
      editor = create(:editor, :full)
      login_as(create(:user, editor:))
      visit editor_settings_path(onglet: 'security')
      click_on 'Demander une modification des adresses IP'
      submit_ips("1.2.3.4\n203.0.113.9")

      expect(page).to have_text('Modification des adresses IP en attente')
      expect(last_request).to have_attributes(target: editor, before: { 'allowed_ips' => ['1.2.3.4', '5.6.7.8'] }, after: { 'allowed_ips' => ['1.2.3.4', '203.0.113.9'] })
      expect(editor.reload.allowed_ips).to eq(['1.2.3.4', '5.6.7.8'])

      last_request.update!(status: 'refused', refusal_reason: 'Adresse inconnue')
      visit editor_settings_path(onglet: 'security')

      expect(page).to have_text('Modification des adresses IP refusée')
      expect(page).to have_text('Motif : Adresse inconnue')
    end
  end

  describe 'on API Particulier', app: :api_particulier do
    it_behaves_like 'a contact asking for new IPs on their habilitation', 'particulier'
  end
end
