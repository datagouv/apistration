RSpec.describe 'Editor: tokens', app: :api_entreprise do
  let(:editor) { create(:editor, :editor_tokens_ready) }
  let(:user) { create(:user, editor:) }

  before do
    login_as(user)
  end

  describe 'index' do
    let!(:active_token) { create(:editor_token, editor:, allowed_ips: ['203.0.113.0/24']) }
    let!(:revoked_token) { create(:editor_token, :blacklisted, editor:) }
    let!(:expired_token) { create(:editor_token, :expired, editor:) }
    let!(:other_editor_token) { create(:editor_token) }

    before do
      visit editor_tokens_path
    end

    it 'lists only the current editor tokens with status badges' do
      expect(page).to have_text(active_token.id.first(8))
      expect(page).to have_text(revoked_token.id.first(8))
      expect(page).to have_text(expired_token.id.first(8))
      expect(page).to have_no_text(other_editor_token.id.first(8))
      expect(page).to have_css('.fr-badge', text: 'Actif')
      expect(page).to have_css('.fr-badge', text: 'Révoqué')
      expect(page).to have_css('.fr-badge', text: 'Expiré')
    end

    it 'displays allowed IPs' do
      expect(page).to have_text('203.0.113.0/24')
    end

    it 'shows the generate button and the nav entry' do
      expect(page).to have_button('Générer un nouveau jeton éditeur')
      expect(page).to have_link('Vos jetons éditeur')
    end

    it 'links to the editor documentation and swagger from the page' do
      expect(page).to have_link(href: developers_path(anchor: 'integration-editeur'))
      expect(page).to have_link(href: editor_openapi_path)
    end
  end

  describe 'header navigation' do
    before do
      visit editor_tokens_path
    end

    it 'shows only the editor sections in the nav menu, without doc links' do
      within('nav.fr-nav') do
        expect(page).to have_link('Habilitations & jetons clients', href: editor_authorization_requests_path)
        expect(page).to have_link('Vos délégations', href: editor_delegations_path)
        expect(page).to have_link('Vos jetons éditeur', href: editor_tokens_path)
        expect(page).to have_no_link('Documentation')
        expect(page).to have_no_link('Swagger')
      end
    end
  end

  describe 'when the editor is not marked ready yet' do
    let(:editor) { create(:editor) }

    it 'still lets the editor generate its editor tokens' do
      visit editor_tokens_path
      click_button 'Générer un nouveau jeton éditeur'

      expect(page).to have_text('Copiez ce jeton maintenant')
      expect(editor.tokens.count).to eq(1)
    end
  end

  describe 'create' do
    before do
      visit editor_tokens_path
      click_button 'Générer un nouveau jeton éditeur'
    end

    it 'emits an editor token creation by the editor' do
      visit editor_tokens_path

      expect { click_button 'Générer un nouveau jeton éditeur' }.to emit_security_event('token.editor_token.created').with(
        actor: { email: user.email, role: 'editor', editor_name: editor.name },
        target: { type: 'editor_token', id: kind_of(String), editor_name: editor.name },
        details: { source: 'editor', editor_id: editor.id }
      )
    end

    it 'creates a token and displays its JWT once with a copy warning' do
      editor_token = editor.tokens.sole

      expect(page).to have_field(readonly: true, with: editor_token.rehash)
      expect(page).to have_text('Copiez ce jeton maintenant')
    end

    it 'never displays the JWT again afterwards' do
      editor_token = editor.tokens.sole

      visit editor_tokens_path

      expect(page).to have_text(editor_token.id.first(8))
      expect(page).to have_no_field(with: editor_token.rehash)
      expect(page).to have_no_text(editor_token.rehash)
    end

    context 'when the editor declares allowed IPs' do
      let(:editor) { create(:editor, :editor_tokens_ready, allowed_ips: ['203.0.113.0/24', '198.51.100.5']) }

      it 'leaves the token list empty, the editor range applying on its own' do
        expect(editor.tokens.sole.allowed_ips).to be_empty
      end
    end
  end

  describe 'edit allowed IPs' do
    let!(:editor_token) { create(:editor_token, editor:) }

    before do
      visit editor_tokens_path
      click_link 'Modifier les IPs'
    end

    it 'updates the whitelist, normalizing exact IPs to /32' do
      fill_in 'editor_token[allowed_ips_text]', with: "203.0.113.10\n198.51.100.0/24"
      click_button 'Enregistrer'

      expect(page).to have_current_path(editor_tokens_path)
      expect(page).to have_text('203.0.113.10/32, 198.51.100.0/24')
    end

    it 'emits an allowlist change with the widened ranges' do
      fill_in 'editor_token[allowed_ips_text]', with: "203.0.113.10\n198.51.100.0/24"

      expect { click_button 'Enregistrer' }.to emit_security_event('token.ip_allowlist.changed').with(
        actor: { email: user.email, role: 'editor', editor_name: editor.name },
        target: { type: 'editor_token', id: editor_token.id, editor_name: editor_token.editor.name },
        details: {
          editor_id: editor.id,
          previous_allowed_ips: [],
          allowed_ips: %w[203.0.113.10/32 198.51.100.0/24],
          added_allowed_ips: %w[203.0.113.10/32 198.51.100.0/24]
        }
      )
    end

    it 'emits no allowlist change when the entries are refused' do
      fill_in 'editor_token[allowed_ips_text]', with: '10.0.0.1'

      expect { click_button 'Enregistrer' }.not_to emit_security_event('token.ip_allowlist.changed')
    end

    it 'rejects invalid entries with an error message' do
      fill_in 'editor_token[allowed_ips_text]', with: '10.0.0.1'
      click_button 'Enregistrer'

      expect(page).to have_text('plage privée ou réservée')
      expect(editor_token.reload.allowed_ips).to be_empty
    end
  end

  describe 'rotate' do
    let!(:editor_token) { create(:editor_token, editor:, allowed_ips: ['203.0.113.0/24']) }

    it 'keeps the token when the editor declines the confirmation, and rotates it once accepted', :js do
      visit editor_tokens_path

      dismiss_confirm(text: 'sera révoqué et remplacé') { click_button 'Renouveler' }

      expect(page).to have_button('Renouveler')
      expect(editor_token.reload).not_to be_blacklisted
      expect(editor.tokens.count).to eq(1)

      accept_confirm(text: 'sera révoqué et remplacé') { click_button 'Renouveler' }

      expect(page).to have_text('Copiez ce jeton maintenant')
      expect(editor_token.reload).to be_blacklisted
    end

    it 'revokes the old token and shows the new JWT once, copying IPs' do
      visit editor_tokens_path
      click_button 'Renouveler'

      new_token = editor.tokens.order(:created_at).last
      expect(editor_token.reload).to be_blacklisted
      expect(new_token.allowed_ips).to eq(editor_token.allowed_ips)
      expect(page).to have_field(readonly: true, with: new_token.rehash)
      expect(page).to have_text('Copiez ce jeton maintenant')
    end

    it 'emits a rotation of the old token naming its replacement' do
      visit editor_tokens_path

      expect { click_button 'Renouveler' }.to emit_security_event('token.editor_token.rotated').with(
        actor: { email: user.email, role: 'editor', editor_name: editor.name },
        target: { type: 'editor_token', id: editor_token.id, editor_name: editor_token.editor.name },
        details: { editor_id: editor.id, replacement_id: satisfy { |id| id.present? && id != editor_token.id } }
      )
    end
  end

  describe 'revoke' do
    let!(:editor_token) { create(:editor_token, editor:) }

    it 'emits a revocation of the token' do
      visit editor_tokens_path

      expect { click_button 'Révoquer' }.to emit_security_event('token.editor_token.revoked').with(
        actor: { email: user.email, role: 'editor', editor_name: editor.name },
        target: { type: 'editor_token', id: editor_token.id, editor_name: editor_token.editor.name },
        details: { editor_id: editor.id }
      )
    end

    it 'blacklists the token and offers no further actions on it' do
      visit editor_tokens_path
      click_button 'Révoquer'

      expect(editor_token.reload).to be_blacklisted
      expect(page).to have_css('.fr-badge', text: 'Révoqué')
      expect(page).to have_no_button('Révoquer')
    end
  end

  describe 'delegations page' do
    let!(:editor_token) { create(:editor_token, editor:) }
    let(:editor) { create(:editor, :editor_tokens_ready) }

    it 'no longer exposes the JWT' do
      visit editor_delegations_path

      expect(page).to have_text('Délégations')
      expect(page).to have_no_text(editor_token.rehash)
      expect(page).to have_no_button('Copier le jeton')
    end
  end

  context 'when the user is not an editor' do
    let(:user) { create(:user) }

    it 'redirects to root' do
      visit editor_tokens_path

      expect(page).to have_current_path(root_path, ignore_query: true)
    end
  end
end
