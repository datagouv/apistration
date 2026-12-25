require 'aws-sdk-s3'

RSpec.describe 'Admin: editor delegation campaigns', app: :api_particulier do
  let(:admin) { create(:user, :admin) }
  let(:editor) { create(:editor, name: 'Crèches & Co', apis: %w[particulier]) }
  let(:particulier_forms) { datapass_fixture('formulaires_api_particulier') }

  before do
    stub_datapass_referential(particulier_forms:)
    login_as(admin)
  end

  it 'creates a campaign from the campaigns tab of the editor page, taking the technical contact of the editor', :js do
    create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr', phone: nil)

    visit admin_editor_path(editor, onglet: EditorDelegationCampaignsHelper::DELEGATION_CAMPAIGNS_TAB)
    click_on 'Créer une campagne'
    expect(page).to have_css('h1', text: 'Nouvelle campagne de délégations')
    expect(page).to have_no_css('pre')
    fill_in 'Nom de la campagne', with: 'VYV'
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

    expect(page).to have_css('h1', text: 'Campagne VYV')
    expect(page).to have_text('Pris sur l\'éditeur : tech@creches.fr (faux numéro de téléphone)')
    expect(editor.delegation_campaigns.sole).to have_attributes(name: 'VYV', api: 'particulier', cadre_juridique_document_required: true, technical_contact_from_editor: true)
    expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_created', admin:)

    click_on 'Retour à la fiche éditeur'
    expect(page).to have_css('#editor-profile-campagnes[aria-selected="true"]')
    expect(page).to have_link('VYV')
    expect(page).to have_text('Tarification d’accueil du jeune enfant (API Particulier)')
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

    before { stub_insee_sirene_open_etablissements }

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
      expect(page).to have_css('#import-without-contact-metier', text: '2 lignes importées sans contact métier complet : ce qui manque sera demandé au signataire')
      expect(EditorDelegationRequest.count).to eq(0)

      click_on 'Confirmer l’import'

      expect(page).to have_text('Import lancé')
      perform_enqueued_jobs(only: EditorDelegationImportJob)
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#import-report', text: "2 créées, 0 mises à jour, 0 habilitations existantes, 0 fermés ou introuvables à l'INSEE, 2 lignes écartées")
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

    it 'shows a running import, then its report once the job finished, without a reload by the admin', :js do
      campaign.start_import!
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#import-running', text: 'Import en cours')
      expect(page).to have_no_link('Modifier la campagne')
      expect(page).to have_no_button('Voir l’aperçu')

      campaign.finish_import!({ 'created' => 3, 'updated' => 0, 'existing_authorization' => 0, 'discarded' => 0, 'failed' => [] }, import_token: campaign.import_token)

      expect(page).to have_css('#import-report', text: '3 créées', wait: 10)
      expect(page).to have_no_css('#import-running')
    end

    it 'refuses a second import while one is running' do
      upload(csv)
      campaign.start_import!

      click_on 'Confirmer l’import'

      expect(page).to have_text('Un import est déjà en cours pour cette campagne')
      expect(enqueued_jobs.count { |job| job['job_class'] == 'EditorDelegationImportJob' }).to eq(0)
    end

    it 'skips an establishment closed at INSEE: flagged at the preview when already known, named in the report, never created' do
      create(:organization, siret: '13002526500013', insee_payload: insee_sirene_fixture_payload('13002526500013').deep_merge('etablissement' => { 'periodesEtablissement' => [{ 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '2025-03-31' }] }))
      stub_insee_sirene_closed_etablissement('13002526500013', closed_on: '2025-03-31')
      upload(csv)

      expect(page).to have_css('#import-summary', text: "Fermé ou introuvable à l'INSEE : 1")
      expect(page).to have_css('#import-insee-check', text: "Fermés ou introuvables selon les dernières données INSEE connues, revérifiés à l'import : 13002526500013")

      click_on 'Confirmer l’import'
      perform_enqueued_jobs(only: EditorDelegationImportJob)
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#import-report', text: "1 créée, 0 mises à jour, 0 habilitations existantes, 1 fermé ou introuvable à l'INSEE")
      expect(page).to have_css('#import-report-closed li', exact_text: '13002526500013 DIRECTION INTERMINISTERIELLE DU NUMERIQUE, fermé le 31/03/2025')
      expect(campaign.editor_delegation_requests.pluck(:siret)).to eq(['21750001600019'])
    end

    it 'refuses a file with an unknown column at the preview' do
      upload("siret,contact_email,contact_metier_mail\n21750001600019,a@creche.fr,typo@creche.fr\n")

      expect(page).to have_css('#import-error', text: 'contact_metier_mail')
      expect(page).to have_no_button('Confirmer l’import')
      expect(ActiveStorage::Blob.count).to eq(0)
    end

    it 'sends back to the campaign with an error when the file is too large', :js do
      upload("siret,contact_email\n#{"21750001600019,a@creche.fr\n" * 200_000}")

      expect(page).to have_css('.fr-alert--error', text: 'Fichier trop volumineux')
      expect(page).to have_current_path(admin_editor_delegation_campaign_path(editor, campaign))
    end

    it 'stays on the campaign page with an error and reports it when no storage service is configured at the preview' do
      allow(Sentry).to receive(:capture_exception)
      allow(ActiveStorage::Blob).to receive(:service).and_return(nil)

      upload(csv)

      expect(page).to have_current_path(admin_editor_delegation_campaign_path(editor, campaign))
      expect(page).to have_css('.fr-alert--error', text: 'Le stockage des fichiers est indisponible')
      expect(page).to have_no_button('Confirmer l’import')
      expect(Sentry).to have_received(:capture_exception).with(an_instance_of(StorageUnavailable).and(having_attributes(cause: an_instance_of(ActiveRecord::RecordInvalid))))
    end

    it 'shows on the campaign page that the storage is unavailable, without importing, when the import fails to read the file back' do
      allow(Sentry).to receive(:capture_exception)
      stub_cnil_data_protection_officers([])
      upload(csv)
      allow(ActiveStorage::Blob.service).to receive(:download).and_raise(Seahorse::Client::NetworkingError.new(Errno::ECONNREFUSED.new))

      click_on 'Confirmer l’import'
      perform_enqueued_jobs(only: EditorDelegationImportJob)
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('#import-report', text: 'le stockage des fichiers est indisponible, réessayez')
      expect(EditorDelegationRequest.count).to eq(0)
      expect(Sentry).to have_received(:capture_exception).with(having_attributes(cause: an_instance_of(Seahorse::Client::NetworkingError)))
    end

    it 'asks to preview the file again, without importing, when the preview was already purged at the confirmation' do
      stub_cnil_data_protection_officers([])
      upload(csv)
      ActiveStorage::Blob.find_each(&:purge)

      click_on 'Confirmer l’import'

      expect(page).to have_current_path(admin_editor_delegation_campaign_path(editor, campaign))
      expect(page).to have_css('.fr-alert--error', text: 'L\'aperçu a expiré')
      expect(EditorDelegationRequest.count).to eq(0)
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

      page.go_back

      expect(page).to have_button('Déposer', disabled: false)
    end

    it 'tells the admin that the server refused a file too large for it, and lets them deposit again', :js do
      browser = page.driver.browser
      browser.network.intercept
      browser.on(:request) do |request|
        request.match?(/documents\z/) ? request.respond(responseCode: 413, body: '<html><body>413 Request Entity Too Large</body></html>') : request.continue
      end

      visit admin_editor_delegation_campaign_path(editor, campaign)
      attach_file 'Fichiers PDF ou zip', Rails.root.join('spec/fixtures/files/21750001600019.pdf')
      click_on 'Déposer'

      expect(page).to have_css('#documents [role=alert]', text: 'Fichiers trop volumineux')
      expect(page).to have_no_css('[role=progressbar]')
      expect(page).to have_button('Déposer', disabled: false)
      expect(page).to have_css('#documents input[type=submit]:focus')
      expect(campaign.editor_delegation_requests.first.cadre_juridique_documents).not_to be_attached
    end

    it 'replaces a convention deposited again under the same name' do
      replaced = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '13002526500013')
      replaced.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4 previous'), filename: '13002526500013.pdf', content_type: 'application/pdf')

      visit admin_editor_delegation_campaign_path(editor, campaign)
      attach_file 'Fichiers PDF ou zip', Rails.root.join('spec/fixtures/files/13002526500013.pdf')
      click_on 'Déposer'

      expect(page).to have_css('#documents-attached', text: 'Fichiers rattachés : 1')
      expect(replaced.reload.cadre_juridique_documents.sole.download).to eq(Rails.root.join('spec/fixtures/files/13002526500013.pdf').binread)
    end

    it 'stops at the first file the storage fails to save, keeps the convention it was to replace and reports the files left unsaved' do
      replaced = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '13002526500013')
      replaced.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4 previous'), filename: '13002526500013.pdf', content_type: 'application/pdf')
      allow(Sentry).to receive(:capture_exception)
      allow(ActiveStorage::Blob.service).to receive(:upload).and_raise(Aws::S3::Errors::ServiceUnavailable.new(nil, 'Service Unavailable'))

      visit admin_editor_delegation_campaign_path(editor, campaign)
      attach_file 'Fichiers PDF ou zip', [Rails.root.join('spec/fixtures/files/13002526500013.pdf'), Rails.root.join('spec/fixtures/files/21750001600019.pdf')]
      click_on 'Déposer'

      expect(page).to have_css('#documents-storage-unavailable', text: 'Le stockage des fichiers est indisponible')
      expect(page).to have_css('#documents-storage-failed', text: 'Fichiers non enregistrés, stockage indisponible : 2')
      expect(page).to have_css('#documents-attached', text: 'Fichiers rattachés : 0')
      expect(replaced.reload.cadre_juridique_documents.sole.download).to eq('%PDF-1.4 previous')
      expect(Sentry).to have_received(:capture_exception).once.with(having_attributes(cause: an_instance_of(Aws::S3::Errors::ServiceUnavailable)))
      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_documents_attached')
    end
  end

  describe 'campaigns list' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:, name: 'LMB', cadre_juridique_document_required: true, technical_contact_from_editor: true) }
    let(:complete_data) { { 'delegue_protection_donnees_email' => 'dpo@creche.fr' } }

    before do
      create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr')
      with_document = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019', imported_data: complete_data)
      with_document.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: 'convention.pdf', content_type: 'application/pdf')
      create(:editor_delegation_request, editor_delegation_campaign: campaign, imported_data: complete_data)
      submitted = create(:editor_delegation_request, editor_delegation_campaign: campaign, imported_data: complete_data, submitted_at: Time.zone.now)
      submitted.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: 'convention.pdf', content_type: 'application/pdf')
    end

    it 'counts as ready to submit only the drafts that lack nothing for the signature, apart from those already submitted' do
      visit admin_editor_path(editor)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(campaign)}", text: '3 établissements, prêts à soumettre : 1, soumis : 1')
    end

    it 'leaves out of the ready ones a draft lacking nothing whose establishment INSEE says is closed' do
      closed_payload = insee_sirene_fixture_payload('21750001600019').deep_merge('etablissement' => { 'periodesEtablissement' => [{ 'etatAdministratifEtablissement' => 'F' }] })
      Organization.find_or_create_by!(siret: '21750001600019').update!(insee_payload: closed_payload)

      visit admin_editor_path(editor)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(campaign)}", text: '3 établissements, prêts à soumettre : 0, soumis : 1')

      visit admin_editor_delegation_campaign_request_path(editor, campaign, EditorDelegationRequest.find_by!(siret: '21750001600019'))

      expect(page).to have_css('.fr-badge', text: "Fermé ou introuvable à l'INSEE")
      expect(page).to have_no_text('Prête pour la signature')
    end

    it 'still lists a campaign whose DataPass form cannot be found, without counting the ready ones' do
      campaign.update_columns(datapass_form_uid: 'formulaire-retire')

      visit admin_editor_path(editor)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(campaign)}", text: 'formulaire-retire (API Particulier), 3 établissements')
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(campaign)}", text: 'prêts à soumettre')
    end
  end

  describe 'campaign page' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:, cadre_juridique_document_required: true) }
    let!(:with_document) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019', imported_data: { 'delegue_protection_donnees_email' => 'dpo@creche.fr', 'contact_metier_given_name' => 'Camille', 'contact_metier_family_name' => 'Martin', 'contact_metier_job_title' => 'Directrice', 'contact_metier_email' => 'metier@creche.fr', 'contact_metier_phone_number' => '0467000000' }) }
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

    it 'names each establishment from INSEE, and flags a closed one' do
      Organization.find_or_create_by!(siret: '21750001600019').update!(insee_payload: insee_sirene_fixture_payload('21750001600019'))
      closed_payload = insee_sirene_fixture_payload('13002526500013').deep_merge('etablissement' => { 'periodesEtablissement' => [{ 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '2025-03-31' }] })
      Organization.find_or_create_by!(siret: '13002526500013').update!(insee_payload: closed_payload)

      visit admin_editor_delegation_campaign_path(editor, campaign)

      within("##{ActionView::RecordIdentifier.dom_id(with_document)}") do
        expect(page).to have_text('MAIRIE')
        expect(page).to have_text('75004 PARIS')
        expect(page).to have_no_css('.fr-badge', text: 'Fermé')
      end
      within("##{ActionView::RecordIdentifier.dom_id(without_document)}") do
        expect(page).to have_text('DIRECTION INTERMINISTERIELLE DU NUMERIQUE')
        expect(page).to have_css('.fr-badge', text: 'Fermé le 31/03/2025')
      end
      within("##{ActionView::RecordIdentifier.dom_id(without_document)}") do
        expect(page).to have_no_text('Cadre juridique document')
      end
      expect(page).to have_css('#establishments-closed', text: '1 établissement fermé ou introuvable à l\'INSEE : exclus des « prêts à soumettre »')

      visit admin_editor_delegation_campaign_request_path(editor, campaign, without_document)

      expect(page).to have_css('.fr-badge', text: "Fermé ou introuvable à l'INSEE")
      expect(page).to have_no_css('#request-preview-missing')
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

    it 'pages the establishments of a large campaign, still counting them all' do
      (EditorDelegationCampaign::Overview::PER_PAGE - 1).times { |index| create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: format('1500000000%04d', index)) }

      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect(page).to have_css('h2', text: "Établissements (#{EditorDelegationCampaign::Overview::PER_PAGE + 1})")
      expect(page).to have_css('#establishments-summary', text: "Sans Cadre juridique document : #{EditorDelegationCampaign::Overview::PER_PAGE}")
      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document)}")
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")

      within('.fr-pagination') { click_on '2' }

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(without_document)}")
      expect(page).to have_css('#establishments-summary', text: "Sans Cadre juridique document : #{EditorDelegationCampaign::Overview::PER_PAGE}")

      visit admin_editor_delegation_campaign_path(editor, campaign, page: 9)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")
    end

    it 'finds an establishment by SIRET, SIREN or requester email, keeping the counters of the whole campaign' do
      visit admin_editor_delegation_campaign_path(editor, campaign)

      fill_in 'Rechercher par SIRET, SIREN ou email du demandeur', with: "2175\u00a00001\u202f6000 19"
      click_on 'Rechercher'

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(without_document)}")
      expect(page).to have_css('#establishments-search-results', text: '1 établissement correspond sur 2')
      expect(page).to have_css('h2', text: 'Établissements (2)')
      expect(page).to have_css('#establishments-summary', text: 'Sans Cadre juridique document : 1')

      fill_in 'Rechercher par SIRET, SIREN ou email du demandeur', with: 'DIRECTRICE@'
      click_on 'Rechercher'

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document)}")
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")

      fill_in 'Rechercher par SIRET, SIREN ou email du demandeur', with: '999999999'
      click_on 'Rechercher'

      expect(page).to have_css('#establishments-no-match')

      expect(page).to have_link('Réinitialiser', href: admin_editor_delegation_campaign_path(editor, campaign, anchor: 'establishments'))
    end

    it 'lists only the establishments the signature still lacks something for' do
      with_document.update!(imported_data: with_document.data.merge('contact_technique_email' => 'tech@creche.fr'))

      visit admin_editor_delegation_campaign_path(editor, campaign)
      check 'À compléter seulement'
      click_on 'Rechercher'

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document)}")
      expect(page).to have_no_css("##{ActionView::RecordIdentifier.dom_id(with_document)}")
      expect(page).to have_checked_field('À compléter seulement')
    end

    it 'keeps the search while moving between pages' do
      (EditorDelegationCampaign::Overview::PER_PAGE + 1).times { |index| create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: format('1500000000%04d', index)) }

      visit admin_editor_delegation_campaign_path(editor, campaign, recherche: '150000000')
      within('.fr-pagination') { click_on '2' }

      expect(page).to have_css('#establishments-search-results', text: "#{EditorDelegationCampaign::Overview::PER_PAGE + 1} établissements correspondent")
      expect(page).to have_field('Rechercher par SIRET, SIREN ou email du demandeur', with: '150000000')
      expect(page).to have_css('tbody tr', count: 1)
    end

    it 'exports the establishments to follow up with the editor' do
      visit admin_editor_delegation_campaign_path(editor, campaign, format: :csv)

      expect(page.response_headers['Content-Disposition']).to include("campagne-creches-co-#{campaign.name.parameterize}-")
      expect(page.body).to start_with(CsvFormatter::BOM)
      lines = CSV.parse(page.body.delete_prefix(CsvFormatter::BOM), col_sep: ';', headers: true)
      expect(lines.find { |line| line['siret'] == '13002526500013' }.to_h).to include(
        'etat_insee' => 'inconnu',
        'contact_email' => 'directrice@creche.fr',
        'statut' => 'brouillon',
        'absent_du_dernier_import' => 'oui',
        'documents' => '0',
        'dpo_pris_a_la_cnil' => 'non',
        'contact_metier_demande_au_signataire' => 'oui',
        'manquant' => 'contact technique, DPO, Cadre juridique document'
      )
    end

    context 'with a DataPass formulaire prefilling more than the title and the scopes' do
      let(:particulier_forms) do
        [
          {
            'uid' => 'api-particulier-tarification-eaje',
            'name' => 'Tarification EAJE',
            'data' => {
              'intitule' => 'Tarification EAJE',
              'description' => 'Calcul de la participation familiale de <nom de la commune>',
              'scopes' => %w[cnav_participation_familiale_eaje_allocataires],
              'duree_conservation_donnees_caractere_personnel' => '36',
              'cas_usage_libre' => 'Crèche municipale',
              'accord_conditions' => false
            }
          }
        ]
      end

      it 'previews in a modal every field the request of an establishment will send to DataPass, flagging what the signature lacks', :js do
        visit admin_editor_delegation_campaign_path(editor, campaign)
        click_on ActionView::RecordIdentifier.dom_id(without_document, :preview)

        within('#main-modal-content') do
          expect(page).to have_css('h1', text: 'Demande du SIRET 13002526500013')
          expect(page).to have_css('#request-preview-missing', text: 'contact technique, DPO et Cadre juridique document')
          expect(page).to have_css('tr', text: /Intitulé\s+Tarification EAJE\s+Formulaire DataPass/)
          expect(page).to have_css('tr', text: /Description\s+Calcul de la participation familiale de <nom de la commune>/)
          expect(page).to have_css('tr', text: 'Allocataires EAJE cnav_participation_familiale_eaje_allocataires')
          expect(page).to have_css('tr', text: /Durée de conservation \(mois\)\s+36/)
          expect(page).to have_css('tr', text: %r{URL du cadre juridique\s+https://www.legifrance.gouv.fr/loi/1})
          expect(page).to have_css('tr', text: /cas_usage_libre\s+Crèche municipale\s+Formulaire DataPass/)
          expect(page).to have_css('tr', text: /accord_conditions\s+false\s+Formulaire DataPass/)
          expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_delegue_protection_donnees_email)}", text: /Non renseigné\s+Manquant à la signature/i)
          expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_contact_technique_email)}", text: /Manquant à la signature/i)
          expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_contact_metier_email)}", text: /À saisir par le signataire/i)
          expect(page).to have_text(/Aucun document\s+Manquant à la signature/i)
        end
        within('#main-modal') { click_on 'Fermer' }

        click_on ActionView::RecordIdentifier.dom_id(with_document, :preview)

        within('#main-modal-content') do
          expect(page).to have_css('h1', text: 'Demande du SIRET 21750001600019')
          expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(with_document, :preview_field_delegue_protection_donnees_email)}", text: /dpo@creche.fr\s+Fichier importé/)
          expect(page).to have_link('21750001600019.pdf')
        end
      end
    end

    it 'shows, in the preview, the business contact the signatory entered and the DPO defaults the signature sends' do
      without_document.update!(signatory_contact_metier: { 'contact_metier_given_name' => 'Camille', 'contact_metier_family_name' => 'Martin', 'contact_metier_job_title' => 'Directrice', 'contact_metier_email' => 'camille.martin@creche.fr', 'contact_metier_phone_number' => '0102030405' })

      visit admin_editor_delegation_campaign_request_path(editor, campaign, without_document)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_contact_metier_email)}", text: /camille.martin@creche.fr\s+Signataire/)
      expect(page).to have_no_text('À saisir par le signataire')
      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_delegue_protection_donnees_phone_number)}", text: /0100000000\s+Valeur par défaut/)
    end

    it 'tells apart, in the preview, the technical contact values the editor gave from the defaults filling the gaps' do
      create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr', phone: nil)
      campaign.update!(technical_contact_from_editor: true)

      visit admin_editor_delegation_campaign_request_path(editor, campaign, without_document)

      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_contact_technique_email)}", text: /tech@creches.fr\s+Éditeur/)
      expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(without_document, :preview_field_contact_technique_phone_number)}", text: /0100000000\s+Valeur par défaut, absente de l’éditeur/)
    end

    it 'exports the invitation link of each establishment, to hand over to the editor' do
      visit admin_editor_delegation_campaign_path(editor, campaign, format: :csv)

      lines = CSV.parse(page.body.delete_prefix(CsvFormatter::BOM), col_sep: ';', headers: true)
      request = campaign.editor_delegation_requests.find_by!(siret: '13002526500013')
      expect(lines.find { |line| line['siret'] == '13002526500013' }['lien_invitation']).to eq(request.invitation_url)
    end

    it 'serves an attached document to the admin' do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      click_on '21750001600019.pdf'

      expect(page.body).to eq('%PDF-1.4')
    end

    it 'stays on the campaign page with an error when the storage fails to serve an attached document' do
      allow(Sentry).to receive(:capture_exception)
      visit admin_editor_delegation_campaign_path(editor, campaign)
      allow(ActiveStorage::Blob.service).to receive(:download).and_raise(Seahorse::Client::NetworkingError.new(Errno::ECONNREFUSED.new))

      click_on '21750001600019.pdf'

      expect(page).to have_current_path(admin_editor_delegation_campaign_path(editor, campaign))
      expect(page).to have_css('.fr-alert--error', text: 'Le stockage des fichiers est indisponible')
      expect(Sentry).to have_received(:capture_exception)
    end
  end

  describe 'modification' do
    let(:campaign) { create(:editor_delegation_campaign, editor:, name: 'VYV', cadre_juridique_url: 'https://www.legifrance.gouv.fr/provisoire') }

    it 'corrects the name and settings of a campaign none of whose requests went to DataPass, and applies them to the establishments already imported' do
      create(:editor_contact, editor:, role: 'technical', email: 'tech@creches.fr')
      imported = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019')

      visit admin_editor_delegation_campaign_path(editor, campaign)
      click_on 'Modifier la campagne'
      fill_in 'Nom de la campagne', with: 'VYV Île-de-France'
      fill_in 'URL du cadre juridique', with: 'https://www.legifrance.gouv.fr/definitive'
      check '« Cadre juridique document » requis pour chaque établissement', allow_label_click: true
      check 'Contact technique pris sur l’éditeur', allow_label_click: true
      click_on 'Enregistrer'

      expect(page).to have_text('Campagne modifiée')
      expect(page).to have_css('h1', text: 'Campagne VYV Île-de-France')
      expect(campaign.reload).to have_attributes(cadre_juridique_url: 'https://www.legifrance.gouv.fr/definitive', cadre_juridique_document_required: true, technical_contact_from_editor: true)
      expect(imported.reload.datapass_data).to include('cadre_juridique_url' => 'https://www.legifrance.gouv.fr/definitive', 'contact_technique_email' => 'tech@creches.fr')
      expect(imported.missing_for_signature).to include('cadre_juridique_document')
      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_updated', admin:, entity: campaign)
      expect(AdminActivity.last.before_attributes).to include('name' => 'VYV', 'cadre_juridique_url' => 'https://www.legifrance.gouv.fr/provisoire')
      expect(AdminActivity.last.after_attributes).to include('name' => 'VYV Île-de-France', 'cadre_juridique_url' => 'https://www.legifrance.gouv.fr/definitive')
    end

    it 'keeps the API and the formulaire once establishments are imported, since their drafts and delegations already carry them' do
      create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019')

      visit edit_admin_editor_delegation_campaign_path(editor, campaign)
      expect(page).to have_text('L’API et le formulaire ne changent plus')
      expect(page).to have_no_select('API')

      page.driver.submit :patch, admin_editor_delegation_campaign_path(editor, campaign), { editor_delegation_campaign: { name: 'VYV', datapass_form_uid: 'api-particulier-tarification-municipale-enfance' } }

      expect(page).to have_text('L\'API et le formulaire DataPass ne changent plus une fois des établissements importés')
      expect(campaign.reload.datapass_form_uid).to eq('api-particulier-tarification-eaje')
    end

    it 'refuses the name of another campaign of the editor' do
      create(:editor_delegation_campaign, editor:, name: 'La Maison Bleue')

      visit edit_admin_editor_delegation_campaign_path(editor, campaign)
      fill_in 'Nom de la campagne', with: 'La Maison Bleue'
      click_on 'Enregistrer'

      expect(page).to have_text('Erreur lors de la modification de la campagne')
      expect(page).to have_text('est déjà pris par une autre campagne de cet éditeur')
      expect(page).to have_css('h1', text: 'Modifier la campagne')
      expect(campaign.reload.name).to eq('VYV')

      click_on 'Annuler'
      expect(page).to have_css('h1', text: 'Campagne VYV')
      expect(page).to have_no_text('Erreur lors de la modification de la campagne')
    end

    it 'refuses to modify a campaign one of whose requests already went to DataPass' do
      imported = create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019')
      imported.authorization_request.update!(external_id: '4242', status: 'submitted')

      visit admin_editor_delegation_campaign_path(editor, campaign)
      expect(page).to have_text('Réglages figés : une demande de la campagne a déjà été envoyée à DataPass')
      expect(page).to have_no_link('Modifier la campagne')

      visit edit_admin_editor_delegation_campaign_path(editor, campaign)
      expect(page).to have_text('Campagne non modifiable')

      page.driver.submit :patch, admin_editor_delegation_campaign_path(editor, campaign), { editor_delegation_campaign: { name: 'Autre nom' } }

      expect(page).to have_text('Campagne non modifiée')
      expect(page).to have_text('Une demande de la campagne a déjà été envoyée à DataPass')
      expect(campaign.reload.name).to eq('VYV')
      expect(AdminActivity.where(name: 'editor_delegation_campaign_updated')).to be_empty
    end
  end

  describe 'deletion' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:) }
    let!(:imported) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019') }
    let!(:imported_delegation) { create(:editor_delegation, editor:, authorization_request: imported.authorization_request, created_via: 'editor_delegation_import') }
    let!(:superseded) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '13002526500013', superseded_at: Time.zone.now) }
    let!(:own_delegation) { create(:editor_delegation, editor:, authorization_request: create(:authorization_request, api: 'particulier', siret: '13002526500013')) }

    before do
      create(:organization, siret: '21750001600019')
      create(:editor_delegation, editor:, authorization_request: superseded.authorization_request, created_via: 'editor_delegation_import', revoked_at: Time.zone.now)
      imported.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: '21750001600019.pdf', content_type: 'application/pdf')
    end

    it 'deletes a campaign with its drafts, documents and import delegations, and warns the CISRT of each delegation still active' do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      fill_in 'confirmation', with: campaign.name

      expect { click_on 'Supprimer la campagne' }.to emit_security_event('delegation.editor.revoked').with(
        actor: { email: admin.email, role: 'admin' },
        target: hash_including(type: 'editor_delegation', id: imported_delegation.id),
        details: { source: 'campaign_deleted', editor_id: editor.id }
      )

      expect(page).to have_text('Campagne supprimée')
      expect(page).to have_css('#editor-profile-campagnes[aria-selected="true"]')
      expect(EditorDelegationCampaign.exists?(campaign.id)).to be(false)
      expect(EditorDelegationRequest.count).to eq(0)
      expect(AuthorizationRequest.where(id: [imported.authorization_request_id, superseded.authorization_request_id])).to be_empty
      expect(EditorDelegation.all).to contain_exactly(own_delegation)
      expect(ActiveStorage::Attachment.where(record_type: 'EditorDelegationRequest')).to be_empty
      expect(Organization.exists?(siret: '21750001600019')).to be(true)
      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_campaign_deleted', admin:, entity: editor, after_attributes: {})
      expect(AdminActivity.last.before_attributes).to include('name' => campaign.name, 'establishments_count' => 2)
    end

    it 'names the admin as the author of the revocations while impersonating a user' do
      impersonated_user = create(:user)
      visit admin_users_path
      click_on dom_id(impersonated_user, :impersonate)

      expect { page.driver.submit :delete, admin_editor_delegation_campaign_path(editor, campaign), { confirmation: campaign.name } }.to emit_security_event('delegation.editor.revoked').with(
        actor: { email: admin.email, role: 'admin' }
      )
    end

    it 'sends back to the campaigns of the editor when the campaign was already deleted from another tab' do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      Admin::EditorDelegationCampaigns::Destroy.call(editor:, record_id: campaign.id, confirmation: campaign.name, admin:, namespace: 'particulier')

      fill_in 'confirmation', with: campaign.name
      click_on 'Supprimer la campagne'

      expect(page).to have_text('Campagne non supprimée')
      expect(page).to have_css('#editor-profile-campagnes[aria-selected="true"]')
    end

    it 'keeps the campaign when the admin did not type its name to confirm' do
      visit admin_editor_delegation_campaign_path(editor, campaign)
      fill_in 'confirmation', with: 'supprimer'

      expect { click_on 'Supprimer la campagne' }.not_to emit_security_event('delegation.editor.revoked')

      expect(page).to have_text("Saisissez « #{campaign.name} » pour confirmer la suppression")
      expect(EditorDelegationCampaign.exists?(campaign.id)).to be(true)
      expect(imported_delegation.reload.revoked_at).to be_nil
    end

    it 'keeps a campaign one of whose requests already went to DataPass' do
      imported.authorization_request.update!(external_id: '4242', status: 'submitted')

      visit admin_editor_delegation_campaign_path(editor, campaign)
      expect(page).to have_text('une demande de la campagne a déjà été envoyée à DataPass')
      expect(page).to have_no_button('Supprimer la campagne')

      page.driver.submit :delete, admin_editor_delegation_campaign_path(editor, campaign), { confirmation: campaign.name }

      expect(page).to have_text('Campagne non supprimée')
      expect(EditorDelegationCampaign.exists?(campaign.id)).to be(true)
      expect(EditorDelegationRequest.count).to eq(2)
      expect(imported_delegation.reload.revoked_at).to be_nil
    end
  end

  describe 'establishment deletion' do
    let(:campaign) { create(:editor_delegation_campaign, :imported, editor:) }
    let!(:draft) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '84095275800000') }
    let!(:draft_delegation) { create(:editor_delegation, editor:, authorization_request: draft.authorization_request, created_via: 'editor_delegation_import') }
    let!(:submitted) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '21750001600019', submitted_at: Time.zone.now) }
    let!(:sent) { create(:editor_delegation_request, editor_delegation_campaign: campaign, siret: '13002526500013') }
    let!(:refused_delegations) do
      [submitted, sent].map { |request| create(:editor_delegation, editor:, authorization_request: request.authorization_request, created_via: 'editor_delegation_import') }
    end

    before do
      sent.authorization_request.update!(external_id: '4242')
    end

    it 'deletes a draft establishment with its draft and its delegation once the admin confirms, even when other establishments of the campaign were submitted', :js do
      visit admin_editor_delegation_campaign_path(editor, campaign)

      dismiss_confirm(text: "Supprimer l'établissement 84095275800000 ?") do
        within("##{dom_id(draft)}") { click_on 'Supprimer' }
      end
      expect(page).to have_css("##{dom_id(draft)}")
      expect(EditorDelegationRequest.exists?(draft.id)).to be(true)

      accept_confirm(text: "Supprimer l'établissement 84095275800000 ?") do
        within("##{dom_id(draft)}") { click_on 'Supprimer' }
      end

      expect(page).to have_text('Établissement supprimé')
      expect(page).to have_no_css("##{dom_id(draft)}")
      expect(EditorDelegationRequest.exists?(draft.id)).to be(false)
      expect(AuthorizationRequest.exists?(draft.authorization_request_id)).to be(false)
      expect(EditorDelegation.exists?(draft_delegation.id)).to be(false)
      expect(campaign.editor_delegation_requests).to contain_exactly(submitted, sent)
    end

    it 'warns the CISRT of the revoked delegation and records the admin activity' do
      visit admin_editor_delegation_campaign_path(editor, campaign)

      expect { within("##{dom_id(draft)}") { click_on 'Supprimer' } }.to emit_security_event('delegation.editor.revoked').with(
        actor: { email: admin.email, role: 'admin' },
        target: hash_including(type: 'editor_delegation', id: draft_delegation.id),
        details: { source: 'request_deleted', editor_id: editor.id }
      )

      expect(AdminActivity.last).to have_attributes(name: 'editor_delegation_request_deleted', admin:, entity: editor, after_attributes: {})
      expect(AdminActivity.last.before_attributes).to eq('campaign_name' => campaign.name, 'siret' => '84095275800000', 'status' => 'draft')
    end

    it 'offers no deletion and refuses it for an establishment whose request was submitted, or sent to DataPass while still a draft' do
      visit admin_editor_delegation_campaign_path(editor, campaign)

      within("##{dom_id(submitted)}") { expect(page).to have_no_button('Supprimer') }
      within("##{dom_id(sent)}") { expect(page).to have_no_button('Supprimer') }

      [submitted, sent].each do |request|
        expect { page.driver.submit :delete, admin_editor_delegation_campaign_request_path(editor, campaign, request), {} }.not_to emit_security_event('delegation.editor.revoked')

        expect(page).to have_text('Établissement non supprimé')
        expect(page).to have_text('La demande de cet établissement a déjà été soumise ou envoyée à DataPass')
        expect(EditorDelegationRequest.exists?(request.id)).to be(true)
      end
      expect(refused_delegations.map { |delegation| delegation.reload.revoked_at }).to all(be_nil)
      expect(AdminActivity.where(name: 'editor_delegation_request_deleted')).to be_empty
    end
  end
end
