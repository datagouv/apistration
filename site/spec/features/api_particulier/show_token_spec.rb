RSpec.describe 'displays the token', app: :api_particulier do
  subject(:got_to_show_token_page) do
    visit api_particulier_token_path(id: token.id)
  end

  let!(:authenticated_user) { create(:user, :demandeur, :contact_technique, :contact_metier) }
  let!(:authorization_request) do
    create(
      :authorization_request,
      :with_demandeur,
      demandeur: authenticated_user,
      api: 'entreprise',
      status: 'validated'
    )
  end

  before do
    login_as(authenticated_user)
    got_to_show_token_page
  end

  describe 'when token is not found' do
    let!(:token) do
      create(:token)
    end

    it 'redirects to the profile' do
      expect(page).to have_current_path(api_particulier_authorization_requests_path, ignore_query: true)
    end
  end

  describe 'when the tokens show cannot be seen' do
    describe 'when the user is not demandeur' do
      let!(:authorization_request) do
        create(
          :authorization_request,
          :with_demandeur,
          :with_contact_technique,
          :with_contact_metier,
          contact_metier: authenticated_user,
          api: 'entreprise',
          status: 'validated'
        )
      end
      let!(:token) do
        create(:token, authorization_request:)
      end

      it 'displays the page' do
        expect(page).to have_current_path(api_particulier_token_path(id: token.id), ignore_query: true)

        expect(page).to have_text('demandeur')
      end

      it 'says which links open a new window' do
        expect(page).to announce_every_new_window
      end

      it 'emits no token reveal' do
        expect { visit api_particulier_token_path(id: token.id) }.not_to emit_security_event('token.api_token.revealed')
      end
    end
  end

  describe 'when the token can be showed' do
    let!(:token) do
      create(:token, authorization_request:)
    end

    it 'displays the page' do
      expect(page).to have_current_path(api_particulier_token_path(id: token.id), ignore_query: true)

      expect(page).to have_text("Jeton d'accès")
    end

    it 'titles the page after the modal it shows' do
      expect(page).to have_title('Utiliser le jeton — API Particulier', exact: true)
    end

    it 'names the token field after the text above it' do
      field = find_field(id: dom_id(token, :token_hash))

      expect(page).to have_css("[id='#{field['aria-labelledby']}']", text: "Jeton d'accès (identifiant technique :#{token.id})")
    end

    it 'says the token is copied', :js do
      click_on 'Copier le jeton'

      expect(page).to have_css('[role="status"]', text: 'Jeton copié')
    end

    it 'keeps the focus on « Copier le jeton » after the copy', :js do
      click_on 'Copier le jeton'

      expect(page).to have_css('[role="status"]', text: 'Jeton copié')
      expect(page.evaluate_script('document.activeElement.textContent').strip).to eq('Copier le jeton')
    end

    it 'emits a token reveal by the demandeur' do
      expect { visit api_particulier_token_path(id: token.id) }.to emit_security_event('token.api_token.revealed').with(
        actor: { email: authenticated_user.email, role: 'user' },
        target: { type: 'token', id: token.id },
        details: { surface: 'user', datapass_id: authorization_request.external_id }
      )
    end
  end
end
