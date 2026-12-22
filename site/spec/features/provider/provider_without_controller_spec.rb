RSpec.describe 'Provider: space of a provider without any declared controller' do
  let(:user) { create(:user, provider_uids:) }

  before { login_as(user) }

  shared_examples 'a closed provider space' do |provider_uid|
    it "redirects every page and export of #{provider_uid} to the home page" do
      [
        provider_path,
        provider_dashboard_path(provider_uid:),
        provider_dashboard_global_path(provider_uid:),
        provider_dashboard_success_path(provider_uid:),
        provider_dashboard_duration_path(provider_uid:),
        provider_dashboard_consumers_path(provider_uid:),
        provider_dashboard_habilitations_path(provider_uid:),
        provider_consumers_csv_path(provider_uid:),
        provider_habilitations_csv_path(provider_uid:)
      ].each do |path|
        visit path

        expect(page).to have_current_path(root_path, ignore_query: true)
      end
    end

    it 'does not offer the provider space in the menu' do
      visit root_path

      expect(page).to have_link(href: endpoints_path)
      expect(page).to have_no_link(href: provider_path)
    end
  end

  context 'with API Entreprise', app: :api_entreprise do
    %w[agencebio agefiph].each do |provider_uid|
      context "with #{provider_uid}" do
        let(:provider_uids) { [provider_uid] }

        it_behaves_like 'a closed provider space', provider_uid
      end
    end

    context 'with another provider which has a dashboard' do
      let(:provider_uids) { %w[agencebio insee] }

      it 'only opens the dashboard of the other provider' do
        visit root_path
        expect(page).to have_link(href: provider_path)

        visit provider_path
        expect(page).to have_current_path(provider_dashboard_path(provider_uid: 'insee'))

        visit provider_dashboard_path(provider_uid: 'agencebio')
        expect(page).to have_current_path(root_path, ignore_query: true)
      end
    end
  end

  context 'with a dashboard on the other API only', app: :api_entreprise do
    let(:provider_uids) { %w[agencebio cnous] }

    it 'redirects the list of dashboards to the home page' do
      visit provider_path

      expect(page).to have_current_path(root_path, ignore_query: true)
    end
  end

  context 'with API Particulier', app: :api_particulier do
    let(:provider_uids) { %w[cnaf] }

    it_behaves_like 'a closed provider space', 'cnaf'
  end
end
