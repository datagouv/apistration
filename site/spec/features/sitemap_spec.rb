require 'rails_helper'

RSpec.describe 'Site map' do
  shared_examples 'a site map reached from the footer' do |site_name, listed_paths|
    before do
      stub_request(:get, %r{\.api\.gouv\.fr/api/pings\z}).to_return(status: 200, body: '[]')
      visit '/'
      within('#footer') { click_link 'Plan du site' }
    end

    it 'is a page of its own, titled Plan du site' do
      expect(page).to have_css('h1', text: 'Plan du site')
      expect(page).to have_title("Plan du site — #{site_name}")
    end

    it 'lists the public pages and the logged-in spaces, each answering without error' do
      hrefs = all('main a[href^="/"]').pluck(:href).uniq

      expect(hrefs).to include(*listed_paths)

      failing = hrefs.filter_map do |href|
        visit href
        "#{href} → #{page.status_code}" unless page.status_code == 200
      end
      expect(failing).to be_empty
    end
  end

  describe 'on API Entreprise', app: :api_entreprise do
    it_behaves_like 'a site map reached from the footer', 'API Entreprise',
      %w[/ /catalogue /fiches /developpeurs /developpeurs/openapi /developpeurs/etat-des-fournisseurs /faq /stats /nouveautes /infolettre
         /compte /compte/demandes /fournisseur /editeur/parametres /editeur/habilitations /editeur/delegations /editeur/tokens
         /mentions-legales /cgu /donnees_personnelles /accessibilite /plan-du-site]
  end

  shared_examples 'a site map reached from the footer of the logged-in spaces' do |provider_uid|
    before { login_as(user) }

    context 'with an editor' do
      let(:user) { create(:user, :editor) }

      it 'is linked from the editor space footer and shows the editor space' do
        visit editor_settings_path
        expect(page).to have_css('.fr-skiplinks a[href="#footer"]', text: 'Pied de page')
        within('#footer') { click_link 'Plan du site' }

        expect(page).to have_css('h1', text: 'Plan du site')
        expect(page).to have_css('h2', text: 'Espace éditeur')
      end
    end

    context 'with a provider' do
      let(:user) { create(:user, provider_uids: [provider_uid]) }

      it 'is linked from the provider space footer and shows the provider space' do
        visit provider_dashboard_path(provider_uid:)
        expect(page).to have_css('.fr-skiplinks a[href="#footer"]', text: 'Pied de page')
        within('#footer') { click_link 'Plan du site' }

        expect(page).to have_css('h1', text: 'Plan du site')
        expect(page).to have_css('h2', text: 'Espace fournisseur')
      end
    end
  end

  describe 'from the API Entreprise logged-in spaces', app: :api_entreprise do
    it_behaves_like 'a site map reached from the footer of the logged-in spaces', 'insee'
  end

  describe 'from the API Particulier logged-in spaces', app: :api_particulier do
    it_behaves_like 'a site map reached from the footer of the logged-in spaces', 'cnous'
  end

  describe 'on API Particulier', app: :api_particulier do
    it_behaves_like 'a site map reached from the footer', 'API Particulier',
      %w[/ /catalogue /fiches /developpeurs /developpeurs/openapi /developpeurs/openapi-v2 /developpeurs/openapi-v3 /developpeurs/etat-des-fournisseurs
         /faq /stats /datapass /nouveautes /infolettre /compte /compte/demandes
         /fournisseur /editeur/parametres /editeur/habilitations /editeur/delegations /editeur/tokens
         /mentions-legales /cgu /donnees_personnelles /accessibilite /plan-du-site]
  end
end
