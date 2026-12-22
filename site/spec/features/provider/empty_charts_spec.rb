RSpec.describe 'Provider: charts of a provider without traffic over the period', app: :api_entreprise do
  before { login_as(create(:user, provider_uids: %w[insee])) }

  it 'gives every line chart a series to draw, even empty' do
    [
      provider_dashboard_global_path(provider_uid: 'insee'),
      provider_dashboard_duration_path(provider_uid: 'insee'),
      provider_dashboard_consumers_path(provider_uid: 'insee'),
      provider_dashboard_habilitations_path(provider_uid: 'insee')
    ].each do |path|
      visit path

      expect(page).to have_css('line-chart')
      expect(page).to have_no_css('line-chart[x="[]"], line-chart[y="[]"]')
    end
  end
end
