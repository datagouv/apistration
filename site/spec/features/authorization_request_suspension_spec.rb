RSpec.describe 'Suspension of a habilitation', app: :api_entreprise do
  include ActiveJob::TestHelper

  let(:demandeur) { create(:user, email: 'demandeur@example.org') }
  let(:admin) { create(:user, :admin) }
  let(:suspended_at) { 1.hour.ago }
  let(:authorization_request) do
    create(:authorization_request, :with_demandeur, demandeur:, status: 'validated', external_id: '46238', demarche: 'editeur-demarche', suspended_at:)
  end
  let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 30.days.from_now.to_i) }

  describe 'an admin suspends it' do
    let(:suspended_at) { nil }

    before { login_as(admin) }

    def suspend(reason)
      visit admin_authorization_request_path(authorization_request, onglet: 'securite')
      within('#suspension') do
        fill_in 'Motif', with: reason
        click_on "Suspendre l'habilitation"
      end
    end

    it 'keeps its DataPass status and its tokens, and shows who suspended it and why' do
      suspend('Jeton publié sur un dépôt')

      expect(authorization_request.reload).to be_suspended
      expect(authorization_request.status).to eq('validated')
      expect(token.reload.blacklisted_at).to be_nil
      expect(page).to have_css('#admin_suspension_notice', text: "Par #{admin.email}. Motif : Jeton publié sur un dépôt")
    end

    it 'is traced in the admin journal and reported to the CISRT, without any email to the contacts' do
      expect {
        perform_enqueued_jobs { suspend('Jeton publié') }
      }.to emit_security_event('habilitation.authorization_request.suspended').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'authorization_request', id: authorization_request.id, datapass_id: '46238' },
        details: { reason: 'Jeton publié' }
      )

      expect(AdminActivity.last).to have_attributes(name: 'authorization_request_suspended', admin:, entity: authorization_request, after_attributes: hash_including('reason' => 'Jeton publié'))
      expect(ActionMailer::Base.deliveries).to be_empty
    end

    it 'is refused without a reason' do
      expect { suspend(' ') }.not_to change(AdminActivity, :count)

      expect(authorization_request.reload).not_to be_suspended
      expect(page).to have_css('.fr-alert--error', text: 'Le motif est obligatoire')
    end
  end

  describe 'an admin reactivates it' do
    let!(:other_token) { create(:token, authorization_request:, name: 'Recette') }
    let!(:expired_token) { create(:token, authorization_request:, name: 'Ancien', exp: 1.month.ago.to_i) }

    before do
      login_as(admin)
      visit admin_authorization_request_path(authorization_request, onglet: 'securite')
    end

    def reactivate
      fill_in 'Motif', with: 'Fuite traitée'
      perform_enqueued_jobs { click_on "Réactiver l'habilitation", class: 'fr-btn' }
    end

    it 'proposes to ban every token still usable, expired ones a contact could extend included' do
      expect(page).to have_checked_field('Production')
      expect(page).to have_checked_field('Recette')
      expect(page).to have_checked_field('Ancien')
    end

    it 'bans at once the tokens left checked and keeps the others' do
      uncheck 'Recette'
      reactivate

      expect(authorization_request.reload).not_to be_suspended
      expect([token, expired_token].map { |banned| banned.reload.blacklisted_at }).to all(be_within(1.minute).of(Time.zone.now))
      expect(other_token.reload.blacklisted_at).to be_nil
    end

    it 'sends no email about the banned tokens unless the admin asks for it' do
      reactivate

      expect(ActionMailer::Base.deliveries).to be_empty
    end

    it 'emails the contacts about the banned tokens when the admin asks for it' do
      uncheck 'Recette'
      uncheck 'Ancien'
      check 'Prévenir les contacts par email des jetons bannis'
      reactivate

      expect(ActionMailer::Base.deliveries.sole.to).to eq(%w[demandeur@example.org])
    end

    it 'is traced with the tokens banned, in the admin journal and to the CISRT' do
      uncheck 'Recette'
      uncheck 'Ancien'

      expect { reactivate }.to emit_security_event('habilitation.authorization_request.reactivated').with(
        actor: { email: admin.email, role: 'admin' },
        target: { type: 'authorization_request', id: authorization_request.id, datapass_id: '46238' },
        details: { reason: 'Fuite traitée', suspended_at: be_within(1.second).of(suspended_at), banned_jtis: [token.id] }
      )

      expect(AdminActivity.order(:created_at).last(2)).to contain_exactly(
        have_attributes(name: 'token_banned', entity: token, admin:),
        have_attributes(name: 'authorization_request_reactivated', entity: authorization_request, after_attributes: hash_including('reason' => 'Fuite traitée', 'banned_jtis' => [token.id]))
      )
    end

    it 'keeps the choices of the admin when the reason is refused, so that sending it again bans no other token' do
      uncheck 'Recette'
      check 'Prévenir les contacts par email des jetons bannis'
      fill_in 'Motif', with: ' '
      click_on "Réactiver l'habilitation", class: 'fr-btn'

      expect(page).to have_css('.fr-alert--error', text: 'Le motif est obligatoire')
      expect(page).to have_checked_field('Production')
      expect(page).to have_unchecked_field('Recette')
      expect(page).to have_checked_field('Prévenir les contacts par email des jetons bannis')
    end

    it 'says how many tokens were banned' do
      uncheck 'Recette'
      reactivate

      expect(page).to have_css('.fr-alert--success', text: 'Jetons bannis : 2')
    end

    it 'stays suspended when a token cannot be banned, none being banned nor journaled' do
      allow(Admin::Tokens::Ban).to receive(:call).and_call_original
      allow(Admin::Tokens::Ban).to receive(:call).with(hash_including(token: other_token)).and_return(double(failure?: true))
      reactivate

      expect(authorization_request.reload).to be_suspended
      expect(Token.where.not(blacklisted_at: nil)).to be_empty
      expect(AdminActivity.count).to eq(0)
    end
  end

  describe 'a contact, during the suspension' do
    before { login_as(demandeur) }

    it 'sees that it is suspended, without the reason, and is offered no use of its tokens' do
      AdminActivity.create!(name: 'authorization_request_suspended', admin:, namespace: 'entreprise', entity: authorization_request, after_attributes: { 'reason' => 'Compte piraté' })

      visit authorization_request_path(authorization_request)

      expect(page).to have_css('#suspension_notice', text: 'Habilitation suspendue par mesure de sécurité')
      expect(page).to have_no_text('Compte piraté')
      %i[simple_copy simple_transfer simple_extend].each { |tile| expect(page).to have_no_css("##{dom_id(token, tile)}") }
      expect(page).to have_no_css("a[href='#{token_path(id: token.id)}'], a[href='#{token_transfer_path(id: token.id)}'], a[href='#{token_extension_path(id: token.id)}']")
      expect(page).to have_no_link('Créer un jeton')
      expect(page).to have_no_css('#simple_view')
    end

    it 'sees its delegations as suspended, and can revoke one' do
      delegation = create(:editor_delegation, authorization_request:)

      visit authorization_request_path(authorization_request)

      within("##{dom_id(delegation)}") do
        expect(page).to have_text('Suspendue')
        click_on 'Révoquer'
      end
      expect(delegation.reload.revoked_at).to be_present
    end

    it 'can neither create nor extend a token, nor delegate the habilitation, even with a page opened before' do
      page.driver.post authorization_request_tokens_path(authorization_request), token: { name: 'Pirate', lifetime_in_months: 18, allowed_ips_text: '203.0.113.10' }
      page.driver.post token_extension_path(id: token.id), token: { lifetime_in_months: 18 }
      page.driver.post authorization_request_delegations_path(authorization_request), editor_id: create(:editor).id

      expect(authorization_request.tokens.reload).to contain_exactly(token)
      expect(token.reload.exp).to be_within(60).of(30.days.from_now.to_i)
      expect(authorization_request.editor_delegations).to be_empty
    end

    it 'can neither display nor share a token' do
      visit token_path(id: token.id)
      expect(page).to have_css('.fr-alert--error')
      expect(page).to have_no_css("##{dom_id(token, :token_hash)}")

      page.driver.post token_transfer_path(id: token.id), email: 'pirate@example.org'
      expect(MagicLink.count).to eq(0)
    end

    it 'is told, in the window opened from a page loaded before, that the action is no longer possible' do
      page.driver.header('Turbo-Frame', 'main-modal-content')

      [token_path(id: token.id), token_transfer_path(id: token.id)].each do |modal|
        visit modal
        expect(page).to have_text("Cette action n'est plus possible")
      end
    end

    it 'can still revoke a token' do
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :revocation_link)}").click
      expect(page).to have_no_text("créez d'abord un nouveau jeton")
      click_on 'Révoquer le jeton'

      expect(token.reload.blacklisted_at).to be_present
    end
  end

  it 'no longer displays the token behind a link shared before the suspension, and says why to the CISRT' do
    authorization_request.update!(suspended_at: nil)
    magic_link = create(:magic_link, token:)
    visit token_show_magic_link_path(access_token: magic_link.access_token)
    expect(page).to have_css("##{dom_id(token, :token_hash)}")
    authorization_request.update!(suspended_at:)

    expect { visit token_show_magic_link_path(access_token: magic_link.access_token) }
      .to emit_security_event('token.api_token.shared_link_accessed').with(details: hash_including(outcome: 'denied', reason: 'suspended'))

    expect(page).to have_no_css("##{dom_id(token, :token_hash)}")
    expect(page).to have_text('Habilitation suspendue')
  end

  describe 'an editor which copies the tokens of its clients, during the suspension' do
    let(:editor) { create(:editor, copy_token: true, form_uids: %w[editeur-demarche]) }

    before { login_as(create(:user, editor:)) }

    it 'is given no token to copy, and none is reported as displayed' do
      expect { visit editor_authorization_requests_path }.not_to emit_security_event('token.api_token.revealed')

      expect(page).to have_css("##{dom_id(authorization_request)}", text: 'Habilitation suspendue')
      expect(page).to have_no_text('Nouveau jeton')
      expect(page).to have_no_css("##{dom_id(token, :token_hash)}", visible: :all)
    end

    it 'cannot generate one' do
      token.destroy!

      expect { page.driver.post editor_authorization_request_token_path(authorization_request) }.not_to change(Token, :count)
    end
  end

  describe 'an admin, during the suspension' do
    before { login_as(admin) }

    it 'cannot create a token either' do
      expect { page.driver.post admin_user_tokens_path(demandeur), authorization_request_id: authorization_request.id, allowed_ips_text: '203.0.113.10' }.not_to change(Token, :count)
    end

    it 'cannot create one either when the suspension comes after the form was submitted' do
      authorization_request.update!(suspended_at: nil)
      AuthorizationRequest.find(authorization_request.id).update!(suspended_at: Time.zone.now)

      result = Admin::Tokens::Create.call(authorization_request:, allowed_ips_text: '203.0.113.10', admin:, namespace: 'entreprise')

      expect(result).to be_a_failure
      expect(authorization_request.tokens.count).to eq(1)
    end

    it 'cannot delegate it to an editor' do
      page.driver.post admin_authorization_request_editor_delegations_path(authorization_request), editor_id: create(:editor).id

      expect(authorization_request.editor_delegations).to be_empty
    end
  end
end
