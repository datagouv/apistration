RSpec.describe 'Provider: associations APIs split between the Interior Ministry and DJEPVA', app: :api_entreprise do
  let(:siaf_titles) { ['Données associations', 'Données fondations', "Journal des démarches d'une association"] }
  let(:rna_v3_titles) { ["Données du RNA d'une association", "Divers documents d'une association"] }

  before do
    login_as(create(:user, provider_uids:))

    {
      'siaf/associations' => 1,
      'siaf/associations_dossiers' => 1,
      'siaf/fondations' => 1,
      'associations' => 2,
      'documents_associations' => 3
    }.each do |controller, calls|
      create_list(:access_log, calls, controller: "api_entreprise/v3_and_more/mi/#{controller}", status: '200', api_version: 'v3', cached: false, duration: '100')
    end

    create_habilitation('Demande SIAF', 'associations_mi_siaf')
    create_habilitation('Demande open data', 'open_data')
  end

  def create_habilitation(intitule, scope)
    create(:authorization_request, :with_organization,
      intitule:, api: 'entreprise', siret: '13002526500013', scopes: [scope],
      first_submitted_at: 1.day.ago, status: :validated)
  end

  def calls_per_endpoint
    chart = find('bar-chart')
    JSON.parse(chart[:x]).first.zip(JSON.parse(chart[:y]).first).to_h
  end

  context 'when the user belongs to the Interior Ministry' do
    let(:provider_uids) { %w[mi] }

    it 'only offers the three SIAF APIs, with their calls and their habilitations' do
      visit provider_dashboard_path(provider_uid: 'mi')
      expect(all('#filter-routes label').map(&:text)).to match_array(siaf_titles)

      visit provider_dashboard_global_path(provider_uid: 'mi')
      expect(calls_per_endpoint).to eq(siaf_titles.index_with(1))

      visit provider_dashboard_habilitations_path(provider_uid: 'mi')
      expect(page).to have_text('Demande SIAF')
      expect(page).to have_no_text('Demande open data')
    end
  end

  context 'when the user belongs to DJEPVA' do
    let(:provider_uids) { %w[djepva] }

    it 'offers the RNA v3 APIs, with their calls under their own names' do
      visit provider_dashboard_path(provider_uid: 'djepva')
      expect(all('#filter-routes label').map(&:text)).to include(*rna_v3_titles)

      visit provider_dashboard_global_path(provider_uid: 'djepva')
      expect(calls_per_endpoint).to eq(rna_v3_titles.zip([2, 3]).to_h)
    end
  end
end
