RSpec.describe 'Admin: editor delegation campaigns', app: :api_particulier do
  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, name: 'Crèches & Co', apis: %w[particulier]) }

  before do
    stub_datapass_referential
    login_as(admin)
  end

  it 'creates a campaign from the campaigns tab of the editor page, taking the technical contact of the editor', :js do
    create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr', phone: nil)

    visit admin_editor_path(editor)
    click_on 'Campagnes de délégations'
    click_on 'Créer une campagne'
    expect(page).to have_no_css('pre')
    find('[role="combobox"]').click
    find_field(type: 'search').fill_in(with: 'jeune enfant')
    find('[role="option"]', text: 'Tarification d’accueil du jeune enfant (api-particulier-tarification-eaje)').click
    expect(page).to have_css('pre', text: 'intitule: Tarification EAJE')
    fill_in 'URL du cadre juridique', with: 'https://www.legifrance.gouv.fr/eaje'
    find('label', text: '« Cadre juridique document » requis pour chaque établissement').click
    find('label', text: 'Contact technique pris sur l’éditeur').click
    expect(page).to have_css('pre', text: 'cadre_juridique_url: https://www.legifrance.gouv.fr/eaje')
    expect(page).to have_css('pre', text: 'contact_technique_email: tech@creches.fr')
    click_on 'Créer la campagne'

    expect(page).to have_css('h1', text: 'Campagne Tarification d’accueil du jeune enfant')
    expect(page).to have_text('Pris sur l\'éditeur : tech@creches.fr (faux numéro de téléphone)')
    expect(editor.delegation_campaigns.sole).to have_attributes(api: 'particulier', cadre_juridique_document_required: true, technical_contact_from_editor: true)
    expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_created', admin:)

    click_on 'Retour à la fiche éditeur'
    expect(page).to have_css('#editor-profile-campagnes[aria-selected="true"]')
    expect(page).to have_link('Tarification d’accueil du jeune enfant (API Particulier)')
  end

  it 'offers only formulaires with data to check, and requires one' do
    visit new_admin_editor_delegation_campaign_path(editor)

    expect(page).to have_select('Formulaire DataPass', with_options: ['Tarification d’accueil du jeune enfant (api-particulier-tarification-eaje)'])
    expect(page).to have_no_select('Formulaire DataPass', with_options: ['API Particulier (api-particulier)'])
    click_on 'Créer la campagne'

    expect(page).to have_text('Erreur lors de la création de la campagne')
    expect(EditorDelegationCampaign.count).to eq(0)
  end

  describe 'import' do
    let(:campaign) { create(:editor_delegation_campaign, editor:) }
    let(:csv) do
      <<~CSV
        siret;contact_email;delegue_protection_donnees_email
        21750001600019;directrice@creche.fr;dpo@creche.fr
        13002526500013;directrice@creche.fr;
        21750001600018;autre@creche.fr;
        13002526500013;autre@creche.fr;
      CSV
    end

    def upload(content)
      file = Tempfile.new(%w[etablissements .csv])
      file.write(content)
      file.close

      visit admin_editor_delegation_campaign_path(editor, campaign)
      attach_file 'Fichier CSV', file.path
      click_on 'Voir l’aperçu'
    end

    it 'previews the file without creating anything, then creates the drafts and delegations once confirmed', :js do
      stub_cnil_data_protection_officers([{ 'Moyen contact DPO email' => 'dpo@etat.fr', 'Moyen contact DPO téléphone' => '144556677' }])
      upload(csv)

      expect(page).to have_css('#import-summary', text: 'À créer : 2')
      expect(page).to have_css('#import-summary', text: 'Rejetée : 1')
      expect(page).to have_css('#import-summary', text: 'Doublon : 1')
      expect(page).to have_css('#import-batches', text: '1 lot de 2 établissements')
      expect(page).to have_text('SIRET invalide')
      expect(page).to have_css('#import-without-data-protection-officer', text: '1 ligne importée sans DPO : il sera cherché à la CNIL')
      expect(page).to have_css('#import-without-contact-metier', text: '2 lignes importées sans contact métier : il sera demandé au signataire')
      expect(EditorDelegationRequest.count).to eq(0)

      click_on 'Confirmer l’import'

      expect(page).to have_text('Import terminé : 2 créées')
      expect(editor.editor_delegations.active.count).to eq(2)
      expect(campaign.editor_delegation_requests.pluck(:siret)).to contain_exactly('21750001600019', '13002526500013')

      perform_enqueued_jobs(only: PrefillDataProtectionOfficersJob)
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#establishments-summary', text: 'DPO pris à la CNIL : 1')
      within("##{ActionView::RecordIdentifier.dom_id(campaign.editor_delegation_requests.find_by!(siret: '13002526500013'))}") do
        expect(page).to have_css('.fr-badge', text: /DPO pris à la CNIL/i)
      end
      expect(campaign.editor_delegation_requests.find_by!(siret: '21750001600019').delegue_protection_donnees_email).to eq('dpo@creche.fr')
    end

    it 'refuses a file with an unknown column at the preview' do
      upload("siret,contact_email,contact_metier_mail\n21750001600019,a@creche.fr,typo@creche.fr\n")

      expect(page).to have_css('#import-error', text: 'contact_metier_mail')
      expect(page).to have_no_button('Confirmer l’import')
      expect(ActiveStorage::Blob.count).to eq(0)
    end
  end

  describe 'documents' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:, cadre_juridique_document_required: true) }

    before { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019') }

    it 'deposits several PDF and reports what was attached and what was not', :js do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      attach_file 'Fichiers PDF ou zip', [Rails.root.join('spec/fixtures/files/21750001600019.pdf'), Rails.root.join('spec/fixtures/files/13002526500013.pdf')]
      click_on 'Déposer'

      expect(page).to have_css('#documents-attached', text: 'Fichiers rattachés : 1')
      expect(page).to have_css('#documents-unknown-siret', text: '13002526500013.pdf')
    end
  end

  describe 'campaign page' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:, cadre_juridique_document_required: true) }
    let!(:with_document) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019', imported_data: { 'delegue_protection_donnees_email' => 'dpo@creche.fr', 'contact_metier_email' => 'metier@creche.fr' }) }
    let!(:without_document) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '13002526500013', contact_email: 'directrice@creche.fr', imported_at: 1.day.ago) }

    before { with_document.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: '21750001600019.pdf', content_type: 'application/pdf') }

    it 'shows per establishment the documents attached and what the signature will lack' do
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#establishments-summary', text: 'Sans Cadre juridique document : 1')
      expect(page).to have_css('#establishments-summary', text: 'Contact métier à saisir par le signataire : 1')
      expect(page).to have_no_css('#establishments-summary', text: 'Sans contact métier')
      expect(page).to have_css('#establishments-no-token', text: 'aucun jeton actif')
      within("##{ActionView::RecordIdentifier.dom_id(without_document)}") do
        expect(page).to have_text('Cadre juridique document')
        expect(page).to have_text('DPO')
        expect(page).to have_text('contact métier à saisir par le signataire')
        expect(page).to have_text('Absent du dernier fichier')
      end
      within("##{ActionView::RecordIdentifier.dom_id(with_document)}") do
        expect(page).to have_link('21750001600019.pdf')
        expect(page).to have_no_text('DPO')
        expect(page).to have_no_text('contact métier')
      end
    end

    it 'shows an establishment whose own DataPass habilitation replaced the draft, without what the signature would lack' do
      superseded = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '35600000000048', superseded_at: Time.zone.now)

      visit admin_editor_delegation_campaign_path(editor, campaign)

      within("##{ActionView::RecordIdentifier.dom_id(superseded)}") do
        expect(page).to have_text('Remplacée par une habilitation DataPass')
        expect(page).to have_no_text('DPO')
      end
      expect(page).to have_css('#establishments-summary', text: 'Sans DPO : 1')
    end

    it 'exports the establishments to follow up with the editor' do
      visit admin_editor_delegation_campaign_path(editor, campaign, format: :csv)

      expect(page.body).to start_with(CsvFormatter::BOM)
      lines = CSV.parse(page.body.delete_prefix(CsvFormatter::BOM), col_sep: ';', headers: true)
      expect(lines.find { |line| line['siret'] == '13002526500013' }.to_h).to include(
        'contact_email' => 'directrice@creche.fr',
        'statut' => 'brouillon',
        'absent_du_dernier_import' => 'oui',
        'documents' => '0',
        'dpo_pris_a_la_cnil' => 'non',
        'contact_metier_demande_au_signataire' => 'oui',
        'manquant' => 'contact technique, DPO, Cadre juridique document'
      )
    end

    it 'serves an attached document to the admin' do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      click_on '21750001600019.pdf'

      expect(page.body).to eq('%PDF-1.4')
    end
  end
end
