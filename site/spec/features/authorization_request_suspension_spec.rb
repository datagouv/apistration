RSpec.describe 'Suspension of a habilitation', app: :api_entreprise do
  let(:demandeur) { create(:user, email: 'demandeur@example.org') }
  let(:admin) { create(:user, :admin) }
  let(:suspended_at) { 1.hour.ago }
  let(:authorization_request) do
    create(:authorization_request, :with_demandeur, demandeur:, status: 'validated', external_id: '46238', demarche: 'editeur-demarche', suspended_at:)
  end
  let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 30.days.from_now.to_i) }

  describe 'a contact, during the suspension' do
    before { login_as(demandeur) }

    it 'sees that it is suspended, without the reason, and is offered no use of its tokens' do
      AdminActivity.create!(name: 'authorization_request_suspended', admin:, namespace: 'entreprise', entity: authorization_request, after_attributes: { 'reason' => 'Compte piraté' })

      visit authorization_request_path(authorization_request)

      expect(page).to have_css('#suspension_notice', text: 'Habilitation suspendue par mesure de sécurité')
      expect(page).to have_no_text('Compte piraté')
      ['Créer un jeton', 'Afficher le jeton', 'Transmettre', 'Prolonger'].each { |action| expect(page).to have_no_link(action) }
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

    it 'can still revoke a token' do
      visit authorization_request_path(authorization_request)
      find("##{dom_id(token, :revocation_link)}").click
      click_on 'Révoquer le jeton'

      expect(token.reload.blacklisted_at).to be_present
    end
  end

  it 'no longer displays the token behind a link shared before the suspension, and says why to the CISRT' do
    magic_link = create(:magic_link, token:)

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
