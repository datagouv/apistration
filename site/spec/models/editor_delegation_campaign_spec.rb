require 'rails_helper'

RSpec.describe EditorDelegationCampaign do
  before { stub_datapass_referential }

  it 'has valid factories' do
    expect(build(:editor_delegation_campaign)).to be_valid
  end

  describe '.build_for' do
    let(:editor) { create(:editor) }

    it 'takes the legal frame URL of the DataPass formulaire by default' do
      formulaires = datapass_fixture('formulaires_api_particulier').map do |formulaire|
        formulaire['uid'] == 'api-particulier-tarification-eaje' ? formulaire.deep_merge('data' => { 'cadre_juridique_url' => 'https://www.legifrance.gouv.fr/eaje' }) : formulaire
      end
      stub_datapass_referential(particulier_forms: formulaires)

      campaign = described_class.build_for(editor, api: 'particulier', datapass_form_uid: 'api-particulier-tarification-eaje')

      expect(campaign.cadre_juridique_url).to eq('https://www.legifrance.gouv.fr/eaje')
    end

    it 'keeps the legal frame URL the admin typed' do
      campaign = described_class.build_for(editor, api: 'particulier', datapass_form_uid: 'api-particulier-tarification-eaje', cadre_juridique_url: 'https://example.gouv.fr/convention')

      expect(campaign.cadre_juridique_url).to eq('https://example.gouv.fr/convention')
    end
  end

  describe '#assign_settings' do
    it 'keeps the formulaire of a campaign with imported establishments, and takes no legal frame URL from the refused one' do
      formulaires = datapass_fixture('formulaires_api_particulier').map do |formulaire|
        formulaire['uid'] == 'api-particulier-tarification-municipale-enfance' ? formulaire.deep_merge('data' => { 'cadre_juridique_url' => 'https://www.legifrance.gouv.fr/municipale' }) : formulaire
      end
      stub_datapass_referential(particulier_forms: formulaires)
      campaign = create(:editor_delegation_campaign)
      create(:editor_delegation_request, editor_delegation_campaign: campaign)

      campaign.assign_settings(datapass_form_uid: 'api-particulier-tarification-municipale-enfance', cadre_juridique_url: '')

      expect(campaign).not_to be_valid
      expect(campaign.errors[:base]).to be_present
      expect(campaign).to have_attributes(datapass_form_uid: 'api-particulier-tarification-eaje', cadre_juridique_url: nil)
    end
  end

  describe 'validations' do
    it 'refuses a DataPass formulaire unknown or without scopes, since its drafts would grant nothing' do
      expect(build(:editor_delegation_campaign, datapass_form_uid: 'api-particulier')).not_to be_valid
      expect(build(:editor_delegation_campaign, datapass_form_uid: 'unknown')).not_to be_valid
    end

    it 'accepts several campaigns of an editor on the same formulaire, one per client, told apart by their name' do
      editor = create(:editor)
      create(:editor_delegation_campaign, editor:, name: 'La Maison Bleue')

      expect(create(:editor_delegation_campaign, editor:, name: 'VYV')).to be_persisted
      expect(build(:editor_delegation_campaign, editor:, name: ' La  Maison Bleue ')).not_to be_valid
      expect(build(:editor_delegation_campaign, name: 'La Maison Bleue')).to be_valid
    end

    it 'refuses an API the editor does not serve, where its delegations could not be created' do
      editor = create(:editor, apis: %w[entreprise])

      expect(build(:editor_delegation_campaign, editor:, api: 'particulier')).not_to be_valid
    end

    it 'accepts a campaign without legal frame URL when each establishment gives its legal frame document, such as the agreement of a nursery' do
      campaign = described_class.build_for(create(:editor), name: 'La Maison Bleue', api: 'particulier', datapass_form_uid: 'api-particulier-tarification-eaje', cadre_juridique_document_required: true)

      expect(campaign.save).to be(true)
      expect(campaign.cadre_juridique_url).to be_nil
    end

    it 'refuses a campaign without legal frame URL nor legal frame document, which DataPass would refuse' do
      expect(build(:editor_delegation_campaign, cadre_juridique_url: nil, cadre_juridique_document_required: false)).not_to be_valid
    end
  end

  describe '#datapass_data' do
    let(:editor) { create(:editor) }
    let(:campaign) { create(:editor_delegation_campaign, editor:, technical_contact_from_editor: true) }

    it 'merges the formulaire data, the legal frame URL and the technical contact of the editor' do
      create(:editor_contact, editor:, role: 'technical', full_name: 'Camille Martin', email: 'Tech@Editor.com', phone: '0612345678')

      expect(campaign.datapass_data).to include(
        'intitule' => 'Tarification EAJE',
        'cadre_juridique_url' => 'https://www.legifrance.gouv.fr/loi/1',
        'contact_technique_given_name' => 'Camille',
        'contact_technique_family_name' => 'Martin',
        'contact_technique_email' => 'tech@editor.com',
        'contact_technique_phone_number' => '0612345678',
        'contact_technique_job_title' => 'Contact technique'
      )
    end

    it 'sends the first and last name of the technical contact as they were entered' do
      create(:editor_contact, editor:, role: 'technical', full_name: 'Ancien Nom', first_name: 'Marie Anne', last_name: 'Dupont')

      expect(campaign.datapass_data).to include(
        'contact_technique_given_name' => 'Marie Anne',
        'contact_technique_family_name' => 'Dupont'
      )
    end

    it 'gives a fake phone number when the technical contact of the editor has none' do
      create(:editor_contact, editor:, role: 'technical', email: 'tech@editor.com', phone: nil)

      expect(campaign.datapass_data['contact_technique_phone_number']).to eq('0100000000')
      expect(campaign.editor_technical_contact).to be_fake_phone_number
    end

    it 'leaves the technical contact out when the campaign does not take it from the editor' do
      create(:editor_contact, editor:, role: 'technical')
      campaign.update!(technical_contact_from_editor: false)

      expect(campaign.datapass_data).not_to have_key('contact_technique_email')
    end

    it 'sends no legal frame URL to DataPass when the campaign has none, even one the formulaire holds' do
      formulaires = datapass_fixture('formulaires_api_particulier').map do |formulaire|
        formulaire['uid'] == 'api-particulier-tarification-eaje' ? formulaire.deep_merge('data' => { 'cadre_juridique_url' => '' }) : formulaire
      end
      stub_datapass_referential(particulier_forms: formulaires)
      campaign.update!(cadre_juridique_url: nil, cadre_juridique_document_required: true)

      expect(campaign.datapass_data).not_to have_key('cadre_juridique_url')
    end
  end
end
