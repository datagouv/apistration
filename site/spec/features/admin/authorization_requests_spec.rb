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

    %w[46238 12000032800019 ESUS].each do |term|
      it "finds a habilitation by #{term}" do
        visit admin_authorization_requests_path
        fill_in 'Rechercher par numéro DataPass, SIRET ou intitulé', with: term
        click_on 'Rechercher'

        expect(page).to have_link('Portail ESUS', href: admin_authorization_request_path(searched))
        expect(page).to have_no_link('Autre démarche')
      end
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

  it 'refuses a habilitation of the other API' do
    authorization_request = create(:authorization_request, api: 'particulier')

    visit admin_authorization_request_path(authorization_request)

    expect(page).to have_text("L'élément auquel vous essayez d'accéder est introuvable")
  end
end
