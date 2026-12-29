RSpec.describe 'Token reveal switched off by its feature flag' do
  let(:demandeur) { create(:user) }
  let(:api) { 'entreprise' }
  let(:authorization_request) { create(:authorization_request, :validated, :with_demandeur, demandeur:, api:, demarche: 'form1') }
  let!(:token) { create(:token, authorization_request:, name: 'Production', exp: 30.days.from_now.to_i) }
  let(:unavailable) { 'Copie et transmission des jetons momentanément indisponibles' }

  before { allow(FeatureFlags).to receive(:token_reveal?).and_return(false) }

  shared_examples 'no token can be retrieved' do
    describe 'a contact of the habilitation' do
      before { login_as(demandeur) }

      it 'is told so on the habilitation, without any link to display or share a token, and keeps the other actions' do
        visit authorization_request_path(id: authorization_request.id)

        expect(page).to have_css('#token_reveal_unavailable', text: unavailable)
        expect(page).to have_no_css("a[href='#{token_path(id: token.id)}'], a[href='#{token_transfer_path(id: token.id)}']")
        expect(page).to have_css("a[href='#{token_extension_path(id: token.id)}']")
        expect(page).to have_css("a[href='#{token_revocation_path(id: token.id)}']")
        expect(page).to have_css("a[href='#{token_stats_path(id: token.id)}']")
      end

      it 'is told so on an archived habilitation which still has an active token' do
        authorization_request.update!(status: 'archived')

        visit authorization_request_path(id: authorization_request.id)

        expect(page).to have_css('#token_reveal_unavailable', text: unavailable)
      end

      it 'is not asked what to do with a token on which the simplified view offers no action' do
        token.update!(exp: 18.months.from_now.to_i)
        create(:token, authorization_request:, name: 'Recette', exp: 12.months.from_now.to_i)

        visit authorization_request_path(id: authorization_request.id)

        expect(page).to have_css('#simple_view_title', text: 'Votre jeton «')
        expect(page).to have_no_css('#simple_token_choice')
        expect(page).to have_no_text('Que voulez-vous faire')
      end

      it 'is not shown the token by its direct address, and no reveal is reported' do
        expect { visit token_path(id: token.id) }.not_to emit_security_event('token.api_token.revealed')

        expect(page).to have_css('.fr-alert--info', text: unavailable)
        expect(page.html).not_to include(token.rehash)
      end

      it 'is told so in the window opened from a page loaded before' do
        page.driver.header('Turbo-Frame', 'main-modal-content')

        [token_path(id: token.id), token_transfer_path(id: token.id)].each do |modal|
          visit modal

          expect(page).to have_css('turbo-frame #token_reveal_unavailable', text: unavailable)
          expect(page.html).not_to include(token.rehash)
        end
      end

      it 'cannot share a token, even with a form opened before' do
        expect { page.driver.post token_create_magic_link_path(id: token.id), email: 'prestataire@example.org' }
          .not_to emit_security_event('token.api_token.shared')

        expect(MagicLink.count).to eq(0)
      end
    end

    it 'does not show the token behind a link already sent, and reports no access to it' do
      magic_link = create(:magic_link, token:)

      expect { visit token_show_magic_link_path(access_token: magic_link.access_token) }
        .not_to emit_security_event('token.api_token.shared_link_accessed')

      expect(page).to have_css('.fr-alert--info', text: 'demandez un nouveau lien à la personne')
      expect(page.html).not_to include(token.rehash)
    end
  end

  context 'with API Entreprise', app: :api_entreprise do
    it_behaves_like 'no token can be retrieved'

    describe 'an editor which copies the tokens of its clients' do
      before { login_as(create(:user, editor: create(:editor, copy_token: true, form_uids: %w[form1]))) }

      it 'is given no token in its list, is told so, and no reveal is reported' do
        expect { visit editor_authorization_requests_path }.not_to emit_security_event('token.api_token.revealed')

        expect(page).to have_css('#token_reveal_unavailable', text: 'Les jetons de vos clients')
        expect(page).to have_css("##{dom_id(authorization_request)}")
        expect(page).to have_no_button('Copier le jeton')
        expect(page).to have_no_css("##{dom_id(authorization_request, :generate_token_button)}")
        expect(page.html).not_to include(token.rehash)
      end
    end
  end

  context 'with API Particulier', app: :api_particulier do
    let(:api) { 'particulier' }

    it_behaves_like 'no token can be retrieved'
  end
end
