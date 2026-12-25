RSpec.describe 'Editor delegation request journey on API Particulier', app: :api_particulier do
  include ActiveJob::TestHelper

  let(:editor_delegation_campaign) do
    create(:editor_delegation_campaign, api: 'particulier', datapass_form_uid: 'api-particulier-tarification-eaje', editor: create(:editor, name: 'Hoptis'))
  end
  let(:editor_delegation_request) do
    create(:editor_delegation_request, :with_dpo, :with_contact_metier, editor_delegation_campaign:, siret: '21340172201787', contact_email: 'creches@saint-exemple.fr')
  end
  let(:user) { create(:user, :with_full_name, email: 'creches@saint-exemple.fr') }

  let!(:datapass) { stub_datapass_formulaires }

  before { login_as(user) }

  it 'submits an API Particulier request, described with the labels of its DataPass definition' do
    visit editor_delegation_request.invitation_path
    click_on 'Continuer'

    expect(page).to have_text('Une demande d’habilitation à l’API Particulier')
    expect(page).to have_text('API Participation familiale EAJE')
    expect(page).to have_text('Allocataires')

    check 'terms_of_service_accepted'
    check 'data_protection_officer_informed'
    perform_enqueued_jobs { click_on 'Soumettre la demande' }

    expect(page).to have_text('Votre demande d’habilitation est soumise')
    expect(page).to have_text('en instruction chez API Particulier')
    expect(datapass).to have_received(:create_demande).with(hash_including(form_uid: 'api-particulier-tarification-eaje'))
  end

  it 'shows the legal frame documents the editor provided for each establishment, then sends them to DataPass with the request' do
    other_establishment = create(:editor_delegation_request, :with_dpo, :with_contact_metier, editor_delegation_campaign:, siret: '21340172200011', contact_email: user.email)
    editor_delegation_request.cadre_juridique_documents.attach(io: Rails.root.join('spec/fixtures/files/convention.pdf').open, filename: '21340172201787.pdf', content_type: 'application/pdf')
    other_establishment.cadre_juridique_documents.attach(io: Rails.root.join('spec/fixtures/files/convention.pdf').open, filename: '21340172200011.pdf', content_type: 'application/pdf')
    other_establishment.cadre_juridique_documents.attach(io: Rails.root.join('spec/fixtures/files/convention.pdf').open, filename: '21340172200011-2.pdf', content_type: 'application/pdf')

    visit editor_delegation_request.invitation_path

    expect(page).to have_css('th', text: 'Cadre juridique')
    expect(page).to have_link('Voir', title: '21340172201787.pdf (SIRET 21340172201787)')

    click_on 'Continuer'
    expect(page).to have_link('Voir le document 1', title: '21340172200011.pdf (SIRET 21340172200011)')
    find_link(title: '21340172200011-2.pdf (SIRET 21340172200011)').click

    expect(page.response_headers['Content-Type']).to eq('application/pdf')

    visit "#{editor_delegation_request.invitation_path}/verification"
    check 'terms_of_service_accepted'
    check 'data_protection_officer_informed'
    perform_enqueued_jobs { click_on 'Soumettre les 2 demandes' }

    expect(datapass).to have_received(:attach_documents).with('1001', 'cadre_juridique_document' => [an_instance_of(ActiveStorage::Attachment), an_instance_of(ActiveStorage::Attachment)])
    expect(datapass).to have_received(:attach_documents).with('1002', 'cadre_juridique_document' => [an_instance_of(ActiveStorage::Attachment)])
  end

  it 'leaves out, saying so, an establishment whose required legal frame document the editor has not sent yet, and submits the others' do
    editor_delegation_campaign.update!(cadre_juridique_document_required: true)
    without_document = create(:editor_delegation_request, :with_dpo, :with_contact_metier, editor_delegation_campaign:, siret: '21340172200011', contact_email: user.email)
    editor_delegation_request.cadre_juridique_documents.attach(io: Rails.root.join('spec/fixtures/files/convention.pdf').open, filename: '21340172201787.pdf', content_type: 'application/pdf')

    visit editor_delegation_request.invitation_path

    expect(page).to have_text('Habilitation DataPass de SIREN 213401722')
    expect(page).to have_text('(SIRET 21340172200011) n’est pas encore proposé : l’éditeur Hoptis ne nous a pas transmis son « Cadre juridique document »')

    click_on 'Continuer'
    check 'terms_of_service_accepted'
    check 'data_protection_officer_informed'
    perform_enqueued_jobs { click_on 'Soumettre la demande' }

    expect(page).to have_text('Votre demande d’habilitation est soumise')
    expect(editor_delegation_request.reload).to be_submitted
    expect(without_document.reload).not_to be_submitted
  end

  it 'has nothing to submit while no establishment of the batch has its required legal frame document' do
    editor_delegation_campaign.update!(cadre_juridique_document_required: true)
    logout

    visit editor_delegation_request.invitation_path

    expect(page).to have_text('Aucune demande n’est à soumettre pour l’instant')
    expect(page).to have_no_text('puis soumettez')

    login_as(user)
    visit editor_delegation_request.invitation_path

    expect(page).to have_text('Aucune demande à soumettre')
    expect(page).to have_text('proposés sur ce même lien dès que l’éditeur Hoptis nous aura transmis les documents manquants')
    expect(page).to have_no_button('Continuer')
  end

  it 'refuses to serve a document of another batch' do
    other_batch_request = create(:editor_delegation_request, editor_delegation_campaign:, siret: '21340172200011', contact_email: 'autre@saint-exemple.fr')
    other_batch_request.cadre_juridique_documents.attach(io: Rails.root.join('spec/fixtures/files/convention.pdf').open, filename: '21340172200011.pdf', content_type: 'application/pdf')

    login_as(user)
    visit "#{editor_delegation_request.invitation_path}/cadre-juridique/#{other_batch_request.cadre_juridique_documents.first.id}"

    expect(page.response_headers['Content-Type']).not_to eq('application/pdf')
    expect(page).to have_no_current_path(%r{/cadre-juridique/})
  end

  it 'sends each establishment its own business contact from the editor file, and the technical contact of the editor' do
    editor_delegation_campaign.update!(technical_contact_from_editor: true)
    create(:editor_contact, editor: editor_delegation_campaign.editor, role: 'technical', full_name: 'Camille Martin', email: 'technique@hoptis.com', phone: '')
    editor_delegation_request.update!(contact_metier_email: 'directrice@creche-saint-exemple.fr', contact_metier_phone_number: '0612345678')

    visit "#{editor_delegation_request.invitation_path}/verification"

    expect(page).to have_text('technique@hoptis.com')

    check 'terms_of_service_accepted'
    check 'data_protection_officer_informed'
    perform_enqueued_jobs { click_on 'Soumettre la demande' }

    expect(datapass).to have_received(:create_demande).with(
      hash_including(
        organization: { siret: '21340172201787' },
        data: hash_including('contact_metier_email' => 'directrice@creche-saint-exemple.fr', 'contact_metier_phone_number' => '0612345678', 'contact_technique_email' => 'technique@hoptis.com', 'contact_technique_phone_number' => '0100000000'),
        metadata: hash_including(fake_technical_contact_phone_number: true)
      )
    )
  end

  it 'answers 404 to the link of an API Entreprise request' do
    entreprise_request = create(:editor_delegation_request, contact_email: user.email, editor_delegation_campaign: create(:editor_delegation_campaign, api: 'entreprise', datapass_form_uid: 'api-entreprise-marches-publics'))

    expect { visit entreprise_request.invitation_path }.to raise_error(ActionController::RoutingError)
  end
end
