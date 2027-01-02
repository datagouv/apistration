require 'rails_helper'

RSpec.describe 'Site map' do
  def pages_left_out_of_the_map
    {
      'connexion et déconnexion' => %w[/compte/se-connecter /compte/dev-login /compte/deconnexion /auth/failure],
      'redirection' => %w[/compte/apres-deconnexion /infolettre/confirmation /editeur /cas_usages],
      'formulaire atteint depuis Vos informations éditeur' => %w[/editeur/parametres/cas-usage/nouveau /editeur/parametres/adresses-ip/modifier],
      'fragment chargé dans une autre page' => %w[/developpeurs/etat-des-fournisseurs/statuts /apis/status /status/apis],
      'fichier' => %w[/robots.txt /open-api.yml /open-api-v2.yml /open-api-v3.yml /open-api-without-deprecated-paths.yml /editeur/open-api.yml],
      'API JSON' => %w[/api/frontal /editeur/api/v1/delegations],
      'route Turbo Native de turbo-rails' => %w[/recede_historical_location /resume_historical_location /refresh_historical_location],
      'page des facilitateurs, protégée par un mot de passe donné hors du site' => %w[/facilitateurs],
      'back-office des agents' => [%r{\A/admin(/|\z)}]
    }.values.flatten
  end

  def pages_served_on(host)
    parameterless_get_routes.filter_map { |route|
      path = route.path.spec.to_s.gsub(/\(.*?\)/, '')
      request = ActionDispatch::Request.new(Rack::MockRequest.env_for("http://#{host}#{path}"))
      path if route.matches?(request) && route.app.matches?(request)
    }.uniq
  end

  def parameterless_get_routes
    Rails.application.routes.routes.select { |route| route.verb == 'GET' && route.path.required_names.empty? }
  end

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

    it 'links every page the site serves, but the ones left out on purpose' do
      hrefs = all('main a[href^="/"]').pluck(:href)
      pages = pages_served_on(URI(page.current_host).host)

      left_out = pages_left_out_of_the_map.flat_map { |pattern| pages.grep(pattern) }

      expect(pages - left_out - hrefs).to be_empty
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
