RSpec.describe 'Admin: editor delegation campaigns', app: :api_particulier do
  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, name: 'Crèches & Co', apis: %w[particulier]) }

  before do
    stub_datapass_referential
    login_as(admin)
  end

  it 'creates a campaign from the editor page, taking the technical contact of the editor' do
    create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr', phone: nil)

    visit admin_editor_path(editor)
    click_on 'Créer une campagne'
    select 'Tarification d’accueil du jeune enfant (api-particulier-tarification-eaje)', from: 'Formulaire DataPass'
    fill_in 'URL du cadre juridique', with: 'https://www.legifrance.gouv.fr/eaje'
    check '« Cadre juridique document » requis pour chaque établissement', exact: false
    check 'Contact technique pris sur l’éditeur', exact: false
    click_on 'Créer la campagne'

    expect(page).to have_css('h1', text: 'Campagne Tarification d’accueil du jeune enfant')
    expect(page).to have_text('Pris sur l\'éditeur : tech@creches.fr (faux numéro de téléphone)')
    expect(editor.delegation_campaigns.sole).to have_attributes(api: 'particulier', cadre_juridique_document_required: true, technical_contact_from_editor: true)
    expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_created', admin:)
  end

  it 'offers only formulaires with data to check, and requires one' do
    visit new_admin_editor_delegation_campaign_path(editor)

    expect(page).to have_select('Formulaire DataPass', with_options: ['Tarification d’accueil du jeune enfant (api-particulier-tarification-eaje)'])
    expect(page).to have_no_select('Formulaire DataPass', with_options: ['API Particulier (api-particulier)'])
    click_on 'Créer la campagne'

    expect(page).to have_text('Erreur lors de la création de la campagne')
    expect(EditorDelegationCampaign.count).to eq(0)
  end
end
