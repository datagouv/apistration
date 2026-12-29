RSpec.describe 'Admin: provider members', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }

  before { login_as(admin) }

  it 'gives access to the dashboard to a new member by default' do
    visit admin_provider_dashboard_members_path('insee')

    fill_in 'Email', with: 'technique@example.gouv.fr'
    click_button 'Ajouter le membre'

    expect(member_row).to have_text('Oui')
    expect(contact.provider_uids).to eq(%w[insee])
  end

  it 'lets an admin add a contact without access, then grant access, then remove the member' do
    visit admin_provider_dashboards_path
    within('tbody tr', text: 'INSEE', match: :first) { click_link 'Gérer les membres' }

    fill_in 'Email', with: 'Technique@Example.gouv.fr'
    select 'Contact technique', from: 'Type'
    uncheck 'Donner accès au tableau de bord', allow_label_click: true
    click_button 'Ajouter le membre'

    expect(page).to have_css('.fr-alert--success', text: 'technique@example.gouv.fr')
    expect(member_row).to have_text('Contact technique').and have_text('Non')
    expect(contact).not_to be_provider

    within(member_row) { click_link 'Modifier' }
    select 'Contact métier', from: 'Type'
    check 'Donner accès au tableau de bord', allow_label_click: true
    click_button 'Enregistrer'

    expect(member_row).to have_text('Contact métier').and have_text('Oui')
    expect(contact).to be_provider

    within(member_row) { click_button 'Retirer' }

    expect(page).to have_text('Aucun membre pour ce fournisseur')
    expect(contact).not_to be_provider
    expect(AdminActivity.pluck(:name)).to contain_exactly('provider_member_added', 'provider_member_updated', 'provider_member_removed')
  end

  it 'refuses a person already member of the provider, keeping what was typed' do
    member = create(:provider_member, provider_uid: 'insee')

    visit admin_provider_dashboard_members_path('insee')
    fill_in 'Email', with: member.email
    click_button 'Ajouter le membre'

    expect(page).to have_css('.fr-error-text', text: 'Cette personne est déjà membre du fournisseur')
    expect(page).to have_field('Email', with: member.email)
  end

  it 'offers no access when the provider has no dashboard' do
    visit admin_provider_dashboard_members_path('agencebio')

    expect(page).to have_text("Ce fournisseur n'a pas de tableau de bord")
    expect(page).to have_no_field(type: 'checkbox')
  end

  def member_row
    find('tbody tr', text: 'technique@example.gouv.fr')
  end

  def contact
    User.find_by!(email: 'technique@example.gouv.fr')
  end
end
