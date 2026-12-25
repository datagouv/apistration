RSpec.describe 'Editor delegation request journey', app: :api_entreprise do
  include ActiveJob::TestHelper

  let(:editor) { create(:editor, name: 'Omnikles ') }
  let(:editor_delegation_campaign) { create(:editor_delegation_campaign, editor:, api: 'entreprise', datapass_form_uid: 'api-entreprise-marches-publics') }
  let(:editor_delegation_request) do
    create(:editor_delegation_request, :with_contact_metier, editor_delegation_campaign:, siret: '21340172201787', contact_email: 'achats@saint-exemple.fr')
  end
  let(:user) { create(:user, :with_full_name, email: 'achats@saint-exemple.fr') }

  let!(:datapass) { stub_datapass_formulaires }

  def fill_in_data_protection_officer(email: 'dpo@saint-exemple.fr', phone: '01 23 45 67 89')
    fill_in 'Adresse électronique', with: email
    fill_in 'Téléphone', with: phone
  end

  def fill_in_contact_metier(email: 'metier@saint-exemple.fr')
    { 'Prénom' => 'Camille', 'Nom' => 'Martin', 'Fonction' => 'Directrice des achats', 'Adresse électronique' => email, 'Téléphone' => '0467000000' }.each do |label, value|
      fill_in label, with: value if page.has_field?(label, wait: false)
    end
  end

  def contact_metier_email_of(request)
    request.reload.contact_metier(campaign_data: editor_delegation_campaign.datapass_data)['contact_metier_email']
  end

  def consent
    check 'terms_of_service_accepted'
    check 'data_protection_officer_informed'
  end

  def create_request(siret, *traits, contact_email: 'achats@saint-exemple.fr')
    create(:editor_delegation_request, :with_contact_metier, *traits, editor_delegation_campaign:, siret:, contact_email:)
  end

  it 'answers 404 to an invalid link' do
    expect { visit '/editeurs/omnikles/habilitation/forged' }.to raise_error(ActionController::RoutingError)
  end

  it 'answers 404 to a link under another editor name' do
    token = editor_delegation_request.generate_token_for(:invitation)

    expect { visit "/editeurs/other/habilitation/#{token}" }.to raise_error(ActionController::RoutingError)
  end

  it 'answers 404 to the link of an establishment whose import a DataPass habilitation replaced' do
    editor_delegation_request.update!(superseded_at: Time.zone.now)

    expect { visit editor_delegation_request.invitation_path }.to raise_error(ActionController::RoutingError)
  end

  describe 'identification' do
    let(:proconnect_user) { user }

    before do
      create_request('21340172200011')
      stub_request(:get, 'https://fca.integ01.dev-agentconnect.fr/api/v2/.well-known/openid-configuration')

      OmniAuth.config.test_mode = true
      OmniAuth.config.mock_auth[:proconnect_api_entreprise] = OmniAuth::AuthHash.new(
        info: { email: proconnect_user.email, first_name: proconnect_user.first_name, last_name: proconnect_user.last_name, uid: proconnect_user.oauth_api_gouv_id },
        extra: { acr: 'eidas1-mfa', raw_info: { siret: '13002526500013' } }
      )
    end

    after { OmniAuth.config.test_mode = false }

    it 'presents the steps and the legal frame without the establishments, then brings the signatory back to them after ProConnect, whatever the SIRET chosen' do
      visit editor_delegation_request.invitation_path

      expect(page).to have_text('Vos 2 habilitations DataPass')
      expect(page).to have_css('.fr-stepper__title', text: 'S’identifier')
      expect(page).to have_text('Complétez ou vérifiez vos contacts')
      expect(page).to have_text('Vous allez soumettre 2 demandes d’habilitation DataPass, une par établissement, pour la démarche « API Entreprise - Marchés publics », en déléguant l’accès technique à l’API Entreprise à l’éditeur Omnikles.')
      expect(page).to have_css('blockquote', text: 'Marchés publics')
      expect(page).to have_text('a***@saint-exemple.fr')
      expect(page).to have_no_text('21340172201787')

      click_on 'login_pro_connect'

      expect(page).to have_css('.fr-stepper__title', text: 'Compléter les contacts')
      expect(page).to have_text('Vos 2 établissements')
      expect(page).to have_text('21340172201787')
    end

    context 'when the ProConnect account is not the one of the batch' do
      let(:proconnect_user) { create(:user, :with_full_name, email: 'autre.personne@saint-exemple.fr') }

      it 'refuses the account without showing anything of the requests' do
        visit editor_delegation_request.invitation_path
        click_on 'login_pro_connect'

        expect(page).to have_text('Ce compte ne correspond pas')
        expect(page).to have_text('autre.personne@saint-exemple.fr')
        expect(page).to have_no_text('21340172201787')
        expect(page).to have_no_text('21340172200011')
        expect(page).to have_no_button('Soumettre les 2 demandes')
      end
    end
  end

  context 'when a stranger opens a step directly' do
    before { login_as(create(:user, email: 'autre.personne@saint-exemple.fr')) }

    it 'sends the stranger back to the link' do
      visit "#{editor_delegation_request.invitation_path}/organisations"

      expect(page).to have_current_path(editor_delegation_request.invitation_path)
    end
  end

  context 'when the batch holds a single request' do
    before { login_as(user) }

    it 'completes the data protection officer, then shows what is signed before signing' do
      visit editor_delegation_request.invitation_path

      expect(page).to have_css('.fr-stepper__title', text: 'Compléter les contacts')
      expect(page).to have_no_field('Prénom')
      expect(page).to have_no_field('Fonction')
      expect(page).to have_text('support@entreprise.api.gouv.fr')

      fill_in 'Téléphone', with: '01 23 45 67 89'
      click_on 'Continuer'

      expect(page).to have_css('.fr-error-text')
      expect(page).to have_field('Téléphone', with: '01 23 45 67 89')

      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_css('.fr-stepper__title', text: 'Vérifier et soumettre')
      expect(page).to have_text('Ce que vous soumettez')
      expect(page).to have_text('Dématérialisation des marchés publics')
      expect(page).to have_text('Informations générales')
      expect(page).to have_text('Données des établissements')
      expect(page).to have_text('dpo@saint-exemple.fr')

      click_on 'Soumettre la demande'

      expect(page).to have_css('.fr-error-text')
      expect(editor_delegation_request.reload).not_to be_submitted

      consent
      click_on 'Soumettre la demande'

      expect(page).to have_text('Votre demande d’habilitation est soumise')
      expect(editor_delegation_request.reload).to be_submitted
      expect(editor_delegation_request.submitted_by_user).to eq(user)
      expect(editor_delegation_request.delegue_protection_donnees_email).to eq('dpo@saint-exemple.fr')
    end

    it 'submits only the establishment shown, even when another one of the batch becomes pending meanwhile' do
      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'
      consent

      pending_meanwhile = create_request('21340172200011', :with_dpo)
      click_on 'Soumettre la demande'

      expect(editor_delegation_request.reload).to be_submitted
      expect(pending_meanwhile.reload).not_to be_submitted
    end

    it 'shows by its identifier a scope the DataPass catalogue does not know yet' do
      definition = datapass_definitions_payload.fetch('api_entreprise')
      allow(datapass).to receive(:get_definition).and_return(definition.merge('scopes' => definition['scopes'].reject { |scope| scope['value'] == 'etablissements' }))

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_text('Autres données')
      expect(page).to have_text('etablissements')
    end

    it 'asks to come back later rather than hiding the data when the DataPass scopes cannot be read' do
      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      allow(datapass).to receive(:get_definition).and_raise(DatapassAPIClient::Error)
      Rails.cache.clear
      click_on 'Continuer'

      expect(page).to have_text('momentanément indisponible')
    end

    it 'asks the signatory for the business contact the editor has not sent, then submits it' do
      editor_delegation_request.update!(contact_metier_given_name: nil, contact_metier_family_name: nil, contact_metier_job_title: nil, contact_metier_email: nil, contact_metier_phone_number: nil)

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_text('Omnikles ne nous a pas toutes transmises.')

      fill_in 'Adresse électronique', with: 'metier@saint-exemple.fr'
      click_on 'Continuer'

      expect(page).to have_css('.fr-error-text')
      expect(page).to have_field('Adresse électronique', with: 'metier@saint-exemple.fr')

      fill_in_contact_metier
      click_on 'Continuer'

      expect(page).to have_css('.fr-stepper__title', text: 'Vérifier et soumettre')
      expect(page).to have_text('Camille Martin')

      consent
      click_on 'Soumettre la demande'

      expect(editor_delegation_request.reload).to be_submitted
      expect(editor_delegation_request.contact_metier(campaign_data: editor_delegation_campaign.datapass_data)).to include('contact_metier_email' => 'metier@saint-exemple.fr', 'contact_metier_job_title' => 'Directrice des achats', 'contact_metier_phone_number' => '0467000000')
    end

    it 'asks only what the editor left out of the business contact, and keeps what it sent' do
      editor_delegation_request.update!(contact_metier_given_name: nil, contact_metier_family_name: nil, contact_metier_job_title: nil, contact_metier_phone_number: nil)

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_text('Ce que Omnikles nous a déjà transmis est conservé')
      expect(all('.fr-label').map { |label| label.text.split(' *').first }).to eq(%w[Prénom Nom Fonction Téléphone])
      expect(page).to have_no_field('Adresse électronique')

      fill_in 'Prénom', with: 'Camille'
      fill_in 'Nom', with: 'Martin'
      fill_in 'Fonction', with: 'Directrice des achats'
      fill_in 'Téléphone', with: '0467000000'
      click_on 'Continuer'
      consent
      perform_enqueued_jobs { click_on 'Soumettre la demande' }

      expect(datapass).to have_received(:create_demande).with(
        hash_including(
          data: hash_including(
            'contact_metier_given_name' => 'Camille', 'contact_metier_family_name' => 'Martin', 'contact_metier_job_title' => 'Directrice des achats',
            'contact_metier_email' => 'achats-metier@saint-exemple.fr', 'contact_metier_phone_number' => '0467000000'
          )
        )
      )
    end

    it 'shows the data protection officer the campaign took from the CNIL list, for the client to check' do
      editor_delegation_request.update!(delegue_protection_donnees_email: 'dpo@montpellier.fr', delegue_protection_donnees_phone_number: '0467000000', data_protection_officer_from_cnil: true)

      visit editor_delegation_request.invitation_path

      expect(page).to have_text('déclaré à la CNIL')
      expect(page).to have_field('Adresse électronique', with: 'dpo@montpellier.fr')

      fill_in 'Adresse électronique', with: 'dpo@saint-exemple.fr'
      click_on 'Continuer'

      expect(editor_delegation_request.reload.delegue_protection_donnees_email).to eq('dpo@saint-exemple.fr')
      expect(editor_delegation_request).not_to be_data_protection_officer_from_cnil
    end

    it 'creates the request in DataPass for the signatory in the background, then submits it with the consents given' do
      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'
      consent
      perform_enqueued_jobs { click_on 'Soumettre la demande' }

      expect(datapass).to have_received(:create_demande).with(
        hash_including(
          form_uid: editor_delegation_campaign.datapass_form_uid,
          organization: { siret: '21340172201787' },
          applicant: hash_including(email: 'achats@saint-exemple.fr'),
          data: hash_including('delegue_protection_donnees_email' => 'dpo@saint-exemple.fr', 'delegue_protection_donnees_phone_number' => '01 23 45 67 89'),
          metadata: { editor_delegation_request_id: editor_delegation_request.id, bulk_submission: true }
        )
      )
      expect(datapass).to have_received(:submit_demande).with('1001', consentement: { terms_of_service_accepted: true, data_protection_officer_informed: true }, notifications: false)
      expect(editor_delegation_request.authorization_request.reload.external_id).to eq('1001')
    end

    it 'fills in DataPass what the client is not asked, and flags a phone number left empty as fake' do
      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer(phone: '')
      click_on 'Continuer'
      consent
      perform_enqueued_jobs { click_on 'Soumettre la demande' }

      expect(datapass).to have_received(:create_demande).with(
        hash_including(
          data: hash_including(
            'delegue_protection_donnees_given_name' => '.',
            'delegue_protection_donnees_family_name' => '.',
            'delegue_protection_donnees_job_title' => 'Délégué à la protection des données',
            'delegue_protection_donnees_phone_number' => '0100000000'
          ),
          metadata: { editor_delegation_request_id: editor_delegation_request.id, bulk_submission: true, fake_dpo_phone_number: true }
        )
      )
    end

    it 'puts the request back to sign, with the reason, when DataPass refuses it' do
      allow(datapass).to receive(:submit_demande).and_raise(
        DatapassAPIClient::UnprocessableEntity.new('422', status: 422, errors: [{ 'detail' => 'Email du délégué à la protection des données n\'est pas délivrable' }])
      )

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'
      consent
      perform_enqueued_jobs { click_on 'Soumettre la demande' }

      expect(editor_delegation_request.reload).not_to be_submitted

      visit editor_delegation_request.invitation_path

      expect(page).to have_text('DataPass a refusé une demande')
      expect(page).to have_text('n\'est pas délivrable')

      allow(datapass).to receive(:submit_demande).and_return({})
      click_on 'Continuer'
      consent
      perform_enqueued_jobs { click_on 'Soumettre la demande' }

      expect(page).to have_text('Votre demande d’habilitation est soumise')
      expect(editor_delegation_request.reload.datapass_error).to be_nil
      expect(datapass).to have_received(:create_demande).once
      expect(datapass).to have_received(:update_demande).with('1001', hash_including(:data))
    end
  end

  context 'when the batch spans several organizations' do
    let!(:same_organization) { create_request('21340172200011') }
    let!(:other_organization) { create_request('21030190500018') }
    let!(:already_submitted) { create_request('21030190500026', :submitted) }
    let!(:of_another_contact) { create_request('21030190500034', contact_email: 'other@exemple.fr') }

    before do
      editor_delegation_request
      login_as(user)
    end

    it 'signs every request at once, with a data protection officer common to the organizations' do
      visit editor_delegation_request.invitation_path

      expect(page).to have_text('Vos 3 habilitations DataPass')
      expect(page).to have_css('.fr-stepper__title', text: 'Compléter les contacts')
      expect(page).to have_text('21030190500018')
      expect(page).to have_no_text('21030190500026')
      expect(page).to have_no_text('21030190500034')

      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_css('.fr-stepper__title', text: 'Vérifier et soumettre')

      consent
      click_on 'Soumettre les 3 demandes'

      expect(page).to have_text('Vos demandes d’habilitation sont soumises')
      expect([editor_delegation_request, same_organization, other_organization].map(&:reload)).to all(be_submitted)
      expect([editor_delegation_request, same_organization, other_organization].map(&:delegue_protection_donnees_email)).to all(eq('dpo@saint-exemple.fr'))
      expect(already_submitted.reload.submitted_by_user).not_to eq(user)
      expect(of_another_contact.reload).not_to be_submitted
    end

    it 'asks one business contact for every establishment the editor sent none for, which the signatory can change for one of them' do
      same_organization.update!(contact_metier_email: nil, contact_metier_given_name: nil, contact_metier_job_title: nil, contact_metier_phone_number: nil)
      other_organization.update!(contact_metier_email: nil)

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'

      expect(page).to have_text('pour 2 de vos établissements')

      fill_in_contact_metier
      click_on 'Continuer'

      expect(page).to have_css('.fr-stepper__title', text: 'Vérifier et soumettre')

      click_on 'Modifier le contact métier'
      click_on 'Indiquer un contact par établissement'
      click_on 'Contact métier du SIRET 21030190500018'
      fill_in 'Adresse électronique', with: 'metier@autre-commune.fr'
      click_on 'Enregistrer'

      expect(page).to have_text('metier@saint-exemple.fr')
      expect(page).to have_text('metier@autre-commune.fr')

      click_on 'Continuer'
      consent
      click_on 'Soumettre les 3 demandes'

      expect(page).to have_text('Vos demandes d’habilitation sont soumises')
      expect(contact_metier_email_of(same_organization)).to eq('metier@saint-exemple.fr')
      expect(same_organization.contact_metier(campaign_data: editor_delegation_campaign.datapass_data)['contact_metier_family_name']).to eq('Petit')
      expect(contact_metier_email_of(other_organization)).to eq('metier@autre-commune.fr')
      expect(contact_metier_email_of(editor_delegation_request)).to eq('achats-metier@saint-exemple.fr')
    end

    it 'keeps to one establishment at a time once the signatory chose so, without a shared form overwriting the contact already given' do
      same_organization.update!(contact_metier_email: nil)
      other_organization.update!(contact_metier_email: nil)

      visit editor_delegation_request.invitation_path
      fill_in_data_protection_officer
      click_on 'Continuer'
      click_on 'Indiquer un contact par établissement'
      click_on 'Contact métier du SIRET 21030190500018'
      fill_in_contact_metier(email: 'metier@autre-commune.fr')
      click_on 'Enregistrer'

      visit "#{editor_delegation_request.invitation_path}/contact-metier"

      expect(page).to have_text('À compléter')
      expect(page).to have_no_field('Adresse électronique')
      expect(contact_metier_email_of(other_organization)).to eq('metier@autre-commune.fr')
    end

    it 'leaves out an establishment closed at INSEE, saying so, and submits the others' do
      create(:organization, siret: '21030190500018', insee_payload: insee_sirene_fixture_payload('21340172201787').deep_merge('etablissement' => { 'siret' => '21030190500018', 'periodesEtablissement' => [{ 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '2025-03-31' }] }))

      visit editor_delegation_request.invitation_path

      expect(page).to have_text('Vos 2 habilitations DataPass')
      expect(page).to have_text('(SIRET 21030190500018) est fermé ou introuvable à l’INSEE')

      fill_in_data_protection_officer
      click_on 'Continuer'
      consent
      click_on 'Soumettre les 2 demandes'

      expect(page).to have_text('Vos demandes d’habilitation sont soumises')
      expect([editor_delegation_request, same_organization].map(&:reload)).to all(be_submitted)
      expect(page).to have_text('(SIRET 21030190500018) est fermé ou introuvable à l’INSEE')
      expect(other_organization.reload).not_to be_submitted
    end

    it 'leaves the excluded establishments pending' do
      visit editor_delegation_request.invitation_path

      fill_in_data_protection_officer
      click_on 'Continuer'
      uncheck 'Soumettre pour le SIRET 21340172200011'
      consent
      click_on 'Soumettre les 3 demandes'

      expect(page).to have_text('Vos demandes d’habilitation sont soumises')
      expect(page).to have_text('1 demande reste en attente de soumission')
      expect(editor_delegation_request.reload).to be_submitted
      expect(other_organization.reload).to be_submitted
      expect(same_organization.reload).not_to be_submitted

      click_on 'La soumettre maintenant'

      expect(page).to have_text('Habilitation DataPass de')
      expect(page).to have_field('Adresse électronique', with: 'dpo@saint-exemple.fr')
    end

    context 'when the editor provided the data protection officer of some organizations only' do
      let!(:other_organization) { create_request('21030190500018', :with_dpo) }

      it 'refuses to go further until every organization has its data protection officer' do
        visit editor_delegation_request.invitation_path

        expect(page).to have_text('À compléter')
        expect(page).to have_text('Complétez le DPD de chaque organisation pour continuer')
        expect(page).to have_no_link('Continuer')

        visit "#{editor_delegation_request.invitation_path}/verification"

        expect(page).to have_current_path(editor_delegation_request.invitation_path)

        click_on 'DPD de SIREN 213401722'
        fill_in_data_protection_officer(email: 'dpo@commune.fr')
        click_on 'Enregistrer'
        click_on 'Continuer'

        consent
        click_on 'Soumettre les 3 demandes'

        expect(page).to have_text('Vos demandes d’habilitation sont soumises')
        expect(same_organization.reload.delegue_protection_donnees_email).to eq('dpo@commune.fr')
        expect(other_organization.reload.delegue_protection_donnees_email).to eq('dpo@saint-exemple.fr')
      end
    end

    context 'when the editor provided a data protection officer common to every organization' do
      let(:editor_delegation_request) { create_request('21340172201787', :with_dpo) }
      let!(:same_organization) { create_request('21340172200011', :with_dpo) }
      let!(:other_organization) { create_request('21030190500018', :with_dpo) }

      it 'changes it for a single organization only' do
        visit editor_delegation_request.invitation_path

        expect(page).to have_text('dpo@saint-exemple.fr')

        click_on 'DPD de SIREN 210301905'
        fill_in 'Adresse électronique', with: 'dpo@autre-commune.fr'
        click_on 'Enregistrer'

        expect(other_organization.reload.delegue_protection_donnees_email).to eq('dpo@autre-commune.fr')
        expect(editor_delegation_request.reload.delegue_protection_donnees_email).to eq('dpo@saint-exemple.fr')
        expect(same_organization.reload.delegue_protection_donnees_email).to eq('dpo@saint-exemple.fr')
      end
    end

    context 'when DataPass is unavailable' do
      before do
        editor_delegation_request
        Rails.cache.clear
        allow(DatapassAPIClient).to receive(:new).and_return(instance_double(DatapassAPIClient).tap do |client|
          allow(client).to receive(:list_formulaires).and_raise(DatapassAPIClient::Error)
          allow(client).to receive(:get_definition).and_raise(DatapassAPIClient::Error)
        end)
      end

      it 'asks the signatory to come back later' do
        visit editor_delegation_request.invitation_path

        fill_in_data_protection_officer
        click_on 'Continuer'

        expect(page).to have_text('momentanément indisponible')
      end
    end
  end

  context 'when every request of the batch is already submitted' do
    let(:editor_delegation_request) { create_request('21340172201787', :submitted) }

    it 'asks to identify before showing anything' do
      visit editor_delegation_request.invitation_path

      expect(page).to have_button('login_pro_connect')
      expect(page).to have_no_text('21340172201787')
    end

    it 'shows the confirmation to the signatory, without any new submission' do
      login_as(user)
      visit editor_delegation_request.invitation_path

      expect(page).to have_text('Votre demande d’habilitation est soumise')
      expect(page).to have_no_button('Soumettre la demande')
    end
  end
end
