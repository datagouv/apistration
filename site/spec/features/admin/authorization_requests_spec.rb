RSpec.describe 'Admin: authorization requests', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }

  before do
    login_as(admin)
  end

  describe 'index' do
    let!(:searched) { create(:authorization_request, :with_demandeur, intitule: 'Portail ESUS', siret: '12000032800019', external_id: '46238') }
    let!(:other) { create(:authorization_request, intitule: 'Autre démarche', siret: '13002526500013') }

    before do
      create(:authorization_request, api: 'particulier', intitule: 'Habilitation particulier')
    end

    it 'lists only the habilitations of the current API' do
      visit admin_authorization_requests_path

      expect(page).to have_link('Portail ESUS')
      expect(page).to have_link('Autre démarche')
      expect(page).to have_no_text('Habilitation particulier')
    end

    def search(term)
      visit admin_authorization_requests_path
      fill_in 'Rechercher par IP autorisée, numéro DataPass, email, SIRET ou intitulé', with: term
      click_on 'Rechercher'
    end

    %w[46238 #46238 12000032800019 ESUS].each do |term|
      it "finds a habilitation by #{term}" do
        search(term)

        expect(page).to have_link('Portail ESUS', href: admin_authorization_request_path(searched))
        expect(page).to have_no_link('Autre démarche')
      end
    end

    it 'finds a habilitation by the email of a contact' do
      create(:user_authorization_request_role, :contact_technique, authorization_request: searched, user: create(:user, email: 'technique@example.org'))

      search('technique@example.org')

      expect(page).to have_link('Portail ESUS')
      expect(page).to have_no_link('Autre démarche')
    end

    it 'finds a habilitation by an IP it allows, saying that the IPs of the calls are not searched' do
      create(:authorization_request_security_settings, authorization_request: searched, allowed_ips: ['203.0.113.0/28'])

      search('203.0.113.5')

      expect(page).to have_link('Portail ESUS')
      expect(page).to have_no_link('Autre démarche')
      expect(page).to have_field('search', with: '203.0.113.5')
      expect(page).to have_text('et non dans les IP des appels')
      expect(page).to have_no_css('#editor-ip-notice')
    end

    it 'says that the IP is the one of an editor, and which habilitations come from it' do
      editor = create(:editor, name: 'Logiciel Mairie', allowed_ips: ['203.0.113.0/28'])
      create(:editor_delegation, authorization_request: searched, editor:)
      create(:authorization_request_security_settings, authorization_request: other, allowed_ips: ['203.0.113.5'])

      search('203.0.113.5')

      within('#editor-ip-notice') do
        expect(page).to have_text("203.0.113.5 est une IP d'éditeur, présente dans les listes de Logiciel Mairie")
        expect(page).to have_link('Logiciel Mairie', href: admin_editor_path(editor))
      end
      expect(page).to have_css("##{dom_id(searched)}", text: "IP d'éditeur")
      expect(page).to have_css("##{dom_id(other)}")
      expect(page).to have_no_css("##{dom_id(other)}", text: "IP d'éditeur")
    end

    it 'keeps the search on the next page' do
      create_list(:authorization_request, Kaminari.config.default_per_page + 1, intitule: 'Cantine')

      search('Cantine')
      click_on '2', match: :first

      expect(page).to have_link('Cantine', count: 1)
      expect(page).to have_field('search', with: 'Cantine')
    end
  end

  describe 'show' do
    let(:authorization_request) do
      create(:authorization_request, :with_demandeur, intitule: 'Portail ESUS', external_id: '46238', scopes: %w[unites_legales_etablissements_insee])
    end
    let!(:token) { create(:token, authorization_request:, intitule: 'Portail ESUS', name: 'Jeton prod') }
    let!(:delegation) { create(:editor_delegation, authorization_request:) }

    before do
      visit admin_authorization_request_path(authorization_request)
    end

    it 'shows the habilitation, its contacts, tokens and delegated editors' do
      expect(page).to have_css('h1', text: 'Portail ESUS')
      expect(page).to have_text('unites_legales_etablissements_insee')
      expect(page).to have_text(authorization_request.demandeur.email)
      expect(page).to have_css("##{dom_id(token)}", text: 'Jeton prod')
      expect(page).to have_link(delegation.editor.name, href: admin_editor_path(delegation.editor))
    end

    it 'links to the request on DataPass in a new tab' do
      expect(page).to have_css("a[href='#{datapass_authorization_request_url(authorization_request)}'][target='_blank'][rel='noopener noreferrer']", text: 'DataPass #46238')
    end
  end

  describe 'delegation to an editor' do
    let(:authorization_request) { create(:authorization_request, :with_demandeur, status: 'validated', external_id: '46238') }
    let!(:editor) { create(:editor, name: 'Logiciel Mairie', siret: '13002526500013', apis: %w[entreprise]) }

    def delegate_to(editor_name)
      select editor_name, from: 'Déléguer à un éditeur'
      click_on 'Déléguer'
    end

    it 'delegates the habilitation to the chosen editor, traced in the admin journal' do
      visit admin_authorization_request_path(authorization_request)

      expect { delegate_to('Logiciel Mairie (SIRET 13002526500013)') }.to change(AdminActivity, :count).by(1)

      expect(authorization_request.editor_delegations.active.sole).to have_attributes(editor:, created_via: 'manual')
      expect(AdminActivity.last).to have_attributes(
        name: 'editor_delegation_granted',
        admin:,
        entity: authorization_request,
        after_attributes: { 'editor_id' => editor.id, 'editor_name' => 'Logiciel Mairie' }
      )
      expect(page).to have_css('.fr-alert--success', text: 'Habilitation déléguée à Logiciel Mairie (SIRET 13002526500013)')
      expect(page).to have_link('Logiciel Mairie', href: admin_editor_path(editor))
    end

    it 'tells the CISRT that an admin delegated the habilitation' do
      visit admin_authorization_request_path(authorization_request)

      expect { delegate_to('Logiciel Mairie (SIRET 13002526500013)') }.to emit_security_event('delegation.editor.granted').with(
        actor: { email: admin.email, role: 'admin' },
        details: { source: 'admin', editor_id: editor.id, datapass_id: '46238' }
      )
    end

    it 'offers only the editors serving the API of the habilitation and not yet delegated' do
      create(:editor, name: 'Logiciel Particulier', apis: %w[particulier])
      create(:editor_delegation, authorization_request:, editor: create(:editor, name: 'Déjà délégué', apis: %w[entreprise]))

      visit admin_authorization_request_path(authorization_request)

      expect(page).to have_select('Déléguer à un éditeur', options: ['Sélectionner un éditeur', 'Logiciel Mairie (SIRET 13002526500013)'])
    end

    context 'when the editor already holds an active delegation' do
      let!(:delegation) { create(:editor_delegation, authorization_request:, editor:) }

      def revoke
        within("##{dom_id(delegation)}") { click_on 'Révoquer' }
      end

      before { visit admin_authorization_request_path(authorization_request) }

      it 'revokes the delegation, traced in the admin journal' do
        expect { revoke }.to change(AdminActivity, :count).by(1)

        expect(delegation.reload.revoked_at).to be_present
        expect(AdminActivity.last).to have_attributes(
          name: 'editor_delegation_revoked',
          admin:,
          entity: authorization_request,
          after_attributes: { 'editor_id' => editor.id, 'editor_name' => 'Logiciel Mairie' }
        )
        expect(page).to have_css('.fr-alert--success', text: 'Délégation révoquée pour Logiciel Mairie (SIRET 13002526500013)')
        expect(page).to have_css("##{dom_id(delegation)}", text: 'révoquée le')
      end

      it 'tells the CISRT that an admin revoked the delegation' do
        expect { revoke }.to emit_security_event('delegation.editor.revoked').with(
          actor: { email: admin.email, role: 'admin' },
          details: { source: 'admin', editor_id: editor.id, datapass_id: '46238' }
        )
      end

      it 'refuses a delegation already revoked meanwhile, without journaling it' do
        delegation.update!(revoked_at: Time.zone.now)

        expect { revoke }.not_to change(AdminActivity, :count)

        expect(page).to have_css('.fr-alert--error', text: "Cette délégation n'existe pas ou a déjà été révoquée.")
      end
    end

    it 'offers no delegation on a habilitation not validated yet' do
      authorization_request.update!(status: 'submitted', validated_at: nil)

      visit admin_authorization_request_path(authorization_request)

      expect(page).to have_text('Habilitation non éligible à la délégation')
      expect(page).to have_no_select('Déléguer à un éditeur')
    end
  end

  it 'refuses a habilitation of the other API' do
    authorization_request = create(:authorization_request, api: 'particulier')

    visit admin_authorization_request_path(authorization_request)

    expect(page).to have_text("L'élément auquel vous essayez d'accéder est introuvable")
  end

  describe 'security settings' do
    let(:authorization_request) { create(:authorization_request, :with_demandeur, external_id: '46238', siret: '12000032800019') }

    def within_security_tab(&)
      within('#authorization-request-securite-panel', &)
    end

    def save_security_settings
      within_security_tab { click_on 'Enregistrer' }
    end

    before { visit admin_authorization_request_path(authorization_request, onglet: 'securite') }

    describe 'unsaved changes of the other forms of the tab', :js do
      it 'warns before losing typed IPs when another form is submitted, and keeps them when the admin cancels' do
        within_security_tab do
          fill_in 'IPs autorisées', with: '203.0.113.0/24'
          fill_in 'Motif', with: 'Jeton volé'
        end

        dismiss_confirm(text: /IPs autorisées.*Suspendre cette habilitation \?/m) { click_on "Suspendre l'habilitation" }

        expect(page).to have_field('IPs autorisées', with: '203.0.113.0/24')
        expect(page).to have_field('Motif', with: 'Jeton volé')
        expect(authorization_request.reload).not_to be_suspended

        accept_confirm(text: 'IPs autorisées') { click_on "Suspendre l'habilitation" }

        expect(page).to have_text('Habilitation suspendue')
        expect(authorization_request.reload).to be_suspended
      end

      it 'warns before losing IPs typed in a form the server refused for another field' do
        within_security_tab do
          fill_in 'IPs autorisées', with: '203.0.113.0/24'
          fill_in 'Appels par minute', with: '2147483648'
        end
        save_security_settings
        expect(page).to have_text('Erreur lors de la mise à jour des réglages de sécurité')

        within_security_tab { fill_in 'Motif', with: 'Jeton volé' }
        dismiss_confirm(text: /IPs autorisées.*Appels par minute/) { click_on "Suspendre l'habilitation" }

        expect(page).to have_field('IPs autorisées', with: '203.0.113.0/24')
      end

      it 'warns before losing a number the browser cannot read' do
        within_security_tab do
          fill_in 'Motif', with: 'Jeton volé'
          fill_in 'Appels par minute', with: '1e'
        end

        dismiss_confirm(text: 'Appels par minute') { click_on "Suspendre l'habilitation" }

        expect(authorization_request.reload).not_to be_suspended
      end

      it 'warns with a confirmation of its own when the submitted form has none' do
        within_security_tab do
          fill_in 'Motif', with: 'Jeton volé'
          fill_in 'IPs autorisées', with: '203.0.113.0/24'
        end

        dismiss_confirm(text: /Motif \(obligatoire\)\.\s+Continuer sans les enregistrer \?/) { save_security_settings }

        expect(page).to have_field('Motif', with: 'Jeton volé')
        expect(authorization_request.reload.security_settings).to be_nil
      end

      it 'warns between the follow-up and the security settings, both ways' do
        within_security_tab { fill_in 'IPs autorisées', with: '203.0.113.0/24' }
        dismiss_confirm(text: 'IPs autorisées') { click_on 'Mettre à jour le suivi' }

        within_security_tab { fill_in 'Note de suivi', with: 'À vérifier' }
        dismiss_confirm(text: 'Note de suivi') { save_security_settings }

        expect(page).to have_field('IPs autorisées', with: '203.0.113.0/24')
        expect(page).to have_field('Note de suivi', with: 'À vérifier')
      end

      it 'submits without any confirmation when no other form was modified' do
        within_security_tab { fill_in 'IPs autorisées', with: '203.0.113.0/24' }
        page.execute_script('window.confirm = () => false')

        save_security_settings

        expect(page).to have_text('Réglages de sécurité mis à jour')
        expect(authorization_request.reload.security_settings.allowed_ips).to eq(['203.0.113.0/24'])
      end
    end

    it 'restricts the habilitation to allowed IPs, traced in the admin journal' do
      within_security_tab { fill_in 'IPs autorisées', with: "203.0.113.0/24\n198.51.100.5" }

      expect { save_security_settings }.to change(AdminActivity, :count).by(1)

      expect(authorization_request.reload.security_settings.allowed_ips).to contain_exactly('203.0.113.0/24', '198.51.100.5')
      expect(AdminActivity.last).to have_attributes(name: 'authorization_request_security_settings_updated', admin:, entity: authorization_request)
      expect(page).to have_current_path(admin_authorization_request_path(authorization_request, onglet: 'securite'))
    end

    it 'tells the CISRT which settings changed, before and after' do
      within_security_tab do
        fill_in 'IPs autorisées', with: '203.0.113.0/24'
        fill_in 'Appels par minute', with: '120'
      end

      expect { save_security_settings }.to emit_security_event('access.authorization_request_security.changed').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'authorization_request', id: authorization_request.id, datapass_id: '46238' },
        details: {
          changed_settings: %w[allowed_ips rate_limit_per_minute],
          before: { 'allowed_ips' => [], 'rate_limit_per_minute' => nil },
          after: { 'allowed_ips' => ['203.0.113.0/24'], 'rate_limit_per_minute' => 120 }
        }
      )
    end

    it 'tells the CISRT nothing when no setting changes, while still journaling the save' do
      expect { save_security_settings }.not_to emit_security_event('access.authorization_request_security.changed')

      expect(AdminActivity.last).to have_attributes(name: 'authorization_request_security_settings_updated', entity: authorization_request)
      expect(page).to have_css('.fr-alert--success')
    end

    it 'refuses an invalid IP and keeps the settings unchanged' do
      within_security_tab { fill_in 'IPs autorisées', with: '203.0.113.0/24, not-an-ip' }

      expect { save_security_settings }.not_to change(AdminActivity, :count)

      expect(authorization_request.reload.security_settings).to be_nil
      within_security_tab { expect(page).to have_css('.fr-error-text', text: 'not-an-ip') }
    end

    it 'refuses a per-minute limit that is not a whole number' do
      within_security_tab { fill_in 'Appels par minute', with: '1.5' }
      save_security_settings

      expect(authorization_request.reload.security_settings).to be_nil
    end

    context 'when the habilitation has limits per group of endpoints' do
      let(:authorization_request) do
        create(:authorization_request, :with_demandeur, external_id: '94875').tap do |habilitation|
          create(:authorization_request_security_settings, authorization_request: habilitation, throttle_overrides: { 'gip_mds' => { 'limit' => 100, 'period' => 60 } })
        end
      end

      it 'shows them read only, and keeps them when the admin saves the other settings' do
        within_security_tab do
          expect(page).to have_css('#throttle_overrides tr', text: /gip_mds\s+100\s+60/)
          expect(page).to have_no_field('throttle_overrides')
          fill_in 'Appels par minute', with: '30'
        end
        save_security_settings

        expect(authorization_request.reload.security_settings).to have_attributes(rate_limit_per_minute: 30, throttle_overrides: { 'gip_mds' => { 'limit' => 100, 'period' => 60 } })
      end
    end

    context 'when a group limited on the habilitation was removed from siade' do
      let(:authorization_request) do
        create(:authorization_request, :with_demandeur, external_id: '94875').tap do |habilitation|
          create(:authorization_request_security_settings, authorization_request: habilitation)
            .update_column(:throttle_overrides, { 'retired_group' => { 'limit' => 100, 'period' => 60 } })
        end
      end

      it 'still lets the admin restrict its IPs during an incident' do
        within_security_tab { fill_in 'IPs autorisées', with: '203.0.113.0/24' }
        save_security_settings

        expect(authorization_request.reload.security_settings.allowed_ips).to eq(['203.0.113.0/24'])
      end
    end

    it 'says when the habilitation has no limit per group of endpoints' do
      within_security_tab { expect(page).to have_text('Aucune limite par groupe.') }
    end

    it 'lets delegated editors call for establishments of the same SIREN' do
      within_security_tab { check 'Accepter les destinataires du même SIREN' }
      save_security_settings

      expect(authorization_request.reload.security_settings.accept_same_siren_recipients).to be true
    end

    it 'lets a client whose servers are abroad call from there, traced in the admin journal and told to the CISRT' do
      within_security_tab { check 'Accepter les appels hors de France' }

      expect { save_security_settings }.to change(AdminActivity, :count).by(1).and(
        emit_security_event('access.authorization_request_security.changed').with(
          actor: { email: admin.email, role: 'admin' },
          target: { type: 'authorization_request', id: authorization_request.id, datapass_id: '46238' },
          details: {
            changed_settings: %w[allow_foreign_ips],
            before: { 'allow_foreign_ips' => false },
            after: { 'allow_foreign_ips' => true }
          }
        )
      )

      expect(authorization_request.reload.security_settings.allow_foreign_ips).to be true
      within_security_tab { expect(page).to have_checked_field('Accepter les appels hors de France') }
    end
  end

  describe 'follow-up' do
    let(:authorization_request) { create(:authorization_request, :with_demandeur, intitule: 'Portail ESUS') }
    let(:note) { "IP partagée par plusieurs organismes\nVérifier avec l'éditeur" }

    def save_follow_up
      within('#suivi') { click_on 'Mettre à jour le suivi' }
    end

    before { visit admin_authorization_request_path(authorization_request, onglet: 'securite') }

    context 'when an admin flags the habilitation with a note' do
      before do
        within('#suivi') do
          check 'Habilitation à suivre'
          fill_in 'Note de suivi', with: note
        end
      end

      it 'saves both and shows them on the habilitation and in the list, traced in the admin journal' do
        expect { save_follow_up }.to change(AdminActivity, :count).by(1)

        expect(page).to have_css('#admin_follow_up_notice', text: 'IP partagée par plusieurs organismes')
        expect(page).to have_css('#admin_follow_up_notice', text: "Dernière modification par #{admin.email}")
        within('#suivi') do
          expect(page).to have_checked_field('Habilitation à suivre')
          expect(page).to have_field('Note de suivi', with: /Vérifier avec l'éditeur/)
        end
        expect(AdminActivity.last).to have_attributes(name: 'authorization_request_follow_up_updated', admin:, entity: authorization_request)
        expect(AdminActivity.last).to have_attributes(before_attributes: { 'needs_follow_up' => false, 'follow_up_note' => nil }, after_attributes: include('needs_follow_up' => true, 'follow_up_note' => /IP partagée/))

        visit admin_authorization_requests_path
        expect(page).to have_css("##{dom_id(authorization_request)}", text: 'À suivre')
      end

      it 'keeps the flag and the note when the security settings are saved' do
        save_follow_up
        within('#authorization-request-securite-panel') do
          fill_in 'Appels par minute', with: '30'
          click_on 'Enregistrer'
        end

        expect(authorization_request.reload.security_settings.rate_limit_per_minute).to eq(30)
        expect(authorization_request).to have_attributes(needs_follow_up: true, follow_up_note: /IP partagée/)
      end

      it 'still names the author of the note once another admin saves it unchanged' do
        save_follow_up
        login_as(create(:user, :admin))
        visit admin_authorization_request_path(authorization_request, onglet: 'securite')
        save_follow_up

        expect(page).to have_css('.fr-alert--success')
        expect(page).to have_css('#admin_follow_up_notice', text: "Dernière modification par #{admin.email}")
      end

      it 'keeps the note once the flag is removed' do
        save_follow_up
        within('#suivi') { uncheck 'Habilitation à suivre' }
        save_follow_up

        expect(page).to have_no_css('#admin_follow_up_notice')
        within('#suivi') { expect(page).to have_field('Note de suivi', with: /IP partagée/) }
        expect(authorization_request.reload.needs_follow_up).to be false
      end
    end

    it 'refuses to flag the habilitation without saying why' do
      within('#suivi') { check 'Habilitation à suivre' }

      expect { save_follow_up }.not_to change(AdminActivity, :count)

      expect(authorization_request.reload.needs_follow_up).to be false
      expect(page).to have_no_css('#admin_follow_up_notice')
      expect(page).to have_css('.fr-alert--error', text: 'Renseignez la note de suivi')
      within('#suivi') { expect(page).to have_css('.fr-error-text', text: 'Renseignez la note de suivi') }
    end
  end
end
