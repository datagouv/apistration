RSpec.describe 'Admin: dashboard of a provider without any declared controller' do
  def create_consumer(api:, intitule:, controller:, scopes:)
    authorization_request = create(:authorization_request, :with_organization,
      api:, intitule:, scopes:, siret: '13002526500013',
      first_submitted_at: 1.day.ago, validated_at: 1.day.ago, status: :validated)
    create(:user_authorization_request_role, authorization_request:, role: 'demandeur')
    create(:access_log, controller:, status: '200', api_version: 'v3', token: create(:token, authorization_request:, intitule:))
  end

  before do
    create_consumer(api: 'entreprise', intitule: 'Consommateur entreprise',
      controller: 'api_entreprise/v3_and_more/insee/etablissements',
      scopes: %w[unites_legales_etablissements_insee])
    create_consumer(api: 'particulier', intitule: 'Consommateur particulier',
      controller: 'api_particulier/v3_and_more/cnous/etudiant_boursier_with_ine',
      scopes: %w[cnous_statut_boursier])

    login_as(create(:user, :admin))
  end

  shared_examples 'a dashboard without consumption' do
    it 'exports no consumer' do
      visit consumers_export_admin_provider_dashboard_path(provider_uid)

      expect(page.body.lines.size).to eq(1)
      expect(page.body).to include('DataPass ID;Intitulé')
    end

    it 'lists no consumer' do
      visit consumers_section_admin_provider_dashboard_path(provider_uid)

      expect(page).to have_text('Aucun consommateur sur la période sélectionnée.')
      expect(page).to have_no_text('Consommateur entreprise')
      expect(page).to have_no_text('Consommateur particulier')
    end

    it 'counts no call' do
      visit global_section_admin_provider_dashboard_path(provider_uid)

      expect(page).to have_css('line-chart[y="[[],[],[]]"]')
      expect(page).to have_css('bar-chart[x="[[]]"]')
    end

    it 'renders the other sections' do
      [
        admin_provider_dashboard_path(provider_uid),
        success_section_admin_provider_dashboard_path(provider_uid),
        duration_section_admin_provider_dashboard_path(provider_uid),
        habilitations_section_admin_provider_dashboard_path(provider_uid),
        habilitations_export_admin_provider_dashboard_path(provider_uid)
      ].each do |path|
        visit path

        expect(page).to have_http_status(:ok)
        expect(page).to have_current_path(path)
      end
    end
  end

  context 'with API Entreprise', app: :api_entreprise do
    let(:provider_uid) { 'agencebio' }

    it_behaves_like 'a dashboard without consumption'

    it 'still lists the habilitations covering its declared scopes, and only those' do
      create(:authorization_request, :with_organization,
        api: 'entreprise', intitule: 'Habilitation bio', siret: '13002526500013',
        scopes: %w[open_data_certifications_bio_agence_bio],
        first_submitted_at: 1.day.ago, status: :validated)

      visit habilitations_section_admin_provider_dashboard_path(provider_uid)

      expect(page).to have_text('Habilitation bio')
      expect(page).to have_no_text('Consommateur entreprise')
    end
  end

  context 'with API Particulier', app: :api_particulier do
    let(:provider_uid) { 'cnaf' }

    it_behaves_like 'a dashboard without consumption'
  end
end
