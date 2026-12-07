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

  describe 'on API Particulier', app: :api_particulier do
    it_behaves_like 'a site map reached from the footer', 'API Particulier',
      %w[/ /catalogue /fiches /developpeurs /developpeurs/openapi /developpeurs/openapi-v2 /developpeurs/openapi-v3 /developpeurs/etat-des-fournisseurs
         /faq /stats /datapass /nouveautes /infolettre /compte /compte/demandes
         /fournisseur /editeur/parametres /editeur/habilitations /editeur/delegations /editeur/tokens
         /mentions-legales /cgu /donnees_personnelles /accessibilite /plan-du-site]
  end
end
