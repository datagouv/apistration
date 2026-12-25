require 'rails_helper'

RSpec.describe EditorDelegationRequest do
  before { stub_datapass_referential }

  it 'has valid factories' do
    expect(build(:editor_delegation_request)).to be_valid
  end

  it 'stores emails stripped and downcased, since the contact email identifies the signatory' do
    request = build(:editor_delegation_request, contact_email: ' Directrice@Creche.FR ')
    request.imported_data = { 'contact_metier_email' => 'Metier@Creche.FR ', 'unknown' => 'ignored' }

    expect(request.contact_email).to eq('directrice@creche.fr')
    expect(request.data).to eq('contact_metier_email' => 'metier@creche.fr')
  end

  it 'anonymizes in staging the signatory and the contacts of the file' do
    allow(Rails.env).to receive(:staging?).and_return(true)
    request = build(:editor_delegation_request, contact_email: 'directrice@creche.fr')
    request.imported_data = {
      'contact_metier_email' => 'metier@creche.fr',
      'contact_metier_given_name' => 'Hélène',
      'contact_metier_family_name' => 'Martin',
      'contact_metier_phone_number' => '0612345678',
      'contact_metier_job_title' => 'Directrice'
    }

    expect(request.contact_email).to match(/\Aanon-\h+@yopmail\.com\z/)
    expect(request.data).to include(
      'contact_metier_email' => match(/\Aanon-\h+@yopmail\.com\z/),
      'contact_metier_given_name' => match(/\APrénom \h+\z/),
      'contact_metier_family_name' => match(/\ANom \h+\z/),
      'contact_metier_phone_number' => '0100000000',
      'contact_metier_job_title' => 'Directrice'
    )
  end

  describe '#missing_for_signature' do
    let(:campaign) { create(:editor_delegation_campaign, cadre_juridique_document_required: true) }
    let(:request) { create(:editor_delegation_request, editor_delegation_campaign: campaign) }

    it 'lists the technical contact, the DPO and the document still missing, not the business contact the signatory enters' do
      expect(request.missing_for_signature).to eq(%w[contact_technique data_protection_officer cadre_juridique_document])
    end

    it 'lists nothing once the file and the documents provide everything' do
      request.update!(imported_data: { 'contact_metier_email' => 'm@creche.fr', 'contact_technique_email' => 't@creche.fr', 'delegue_protection_donnees_email' => 'dpo@creche.fr' })
      request.cadre_juridique_documents.attach(io: StringIO.new('%PDF-1.4'), filename: "#{request.siret}.pdf", content_type: 'application/pdf')

      expect(request.missing_for_signature).to be_empty
    end

    it 'does not ask for a document when the campaign does not require one' do
      campaign.update!(cadre_juridique_document_required: false)

      expect(request.missing_for_signature).not_to include('cadre_juridique_document')
    end
  end

  describe 'invitation token' do
    let(:editor_delegation_request) { create(:editor_delegation_request) }

    it 'resolves the request' do
      token = editor_delegation_request.generate_token_for(:invitation)

      expect(described_class.find_by_token_for(:invitation, token)).to eq(editor_delegation_request)
    end

    it 'is stable, so that links can be generated again' do
      token = editor_delegation_request.generate_token_for(:invitation)

      expect(described_class.find(editor_delegation_request.id).generate_token_for(:invitation)).to eq(token)
    end

    it 'is reachable under the editor name' do
      editor_delegation_request.editor.update!(name: 'Omnikles ')

      expect(editor_delegation_request.invitation_path).to eq("/editeurs/omnikles/habilitation/#{editor_delegation_request.generate_token_for(:invitation)}")
    end

    it 'rejects a forged token' do
      expect(described_class.find_by_token_for(:invitation, 'forged')).to be_nil
    end
  end

  describe 'data protection officer' do
    subject(:editor_delegation_request) { build(:editor_delegation_request, :with_dpo) }

    it 'requires an email only, the phone being optional' do
      editor_delegation_request.assign_attributes(delegue_protection_donnees_given_name: nil, delegue_protection_donnees_job_title: nil, delegue_protection_donnees_phone_number: ' ')

      expect(editor_delegation_request).to be_valid(:data_protection_officer)

      editor_delegation_request.delegue_protection_donnees_email = ' '

      expect(editor_delegation_request).not_to be_valid(:data_protection_officer)
      expect(editor_delegation_request.errors.attribute_names).to eq([:delegue_protection_donnees_email])
    end

    it 'requires a valid email' do
      editor_delegation_request.delegue_protection_donnees_email = 'not an email'

      expect(editor_delegation_request).not_to be_valid(:data_protection_officer)
    end

    it 'is not required outside of this step' do
      expect(build(:editor_delegation_request)).to be_valid
    end
  end

  describe 'submission' do
    subject(:editor_delegation_request) do
      build(:editor_delegation_request, :with_dpo, submitted_at: Time.zone.now, submitted_by_user: create(:user), terms_of_service_accepted: '1', data_protection_officer_informed: '1')
    end

    it 'is valid once both boxes are checked by an agent' do
      expect(editor_delegation_request).to be_valid(:submission)
    end

    it 'requires both boxes' do
      editor_delegation_request.terms_of_service_accepted = '0'
      editor_delegation_request.data_protection_officer_informed = nil

      expect(editor_delegation_request).not_to be_valid(:submission)
      expect(editor_delegation_request.errors.attribute_names).to contain_exactly(:terms_of_service_accepted, :data_protection_officer_informed)
    end

    it 'requires the data protection officer' do
      editor_delegation_request.delegue_protection_donnees_email = nil

      expect(editor_delegation_request).not_to be_valid(:submission)
    end
  end

  describe 'business contact' do
    let(:editor_delegation_request) { create(:editor_delegation_request, contact_metier_email: 'metier@editeur.fr') }

    it 'counts as missing while one of the fields DataPass requires is missing, even with the email the editor sent' do
      expect(editor_delegation_request.contact_metier_missing?(campaign_data: {})).to be(true)
    end

    it 'completes the contact the editor sent with what the signatory entered, without replacing the editor values' do
      editor_delegation_request.update!(signatory_contact_metier: { 'contact_metier_given_name' => 'Camille', 'contact_metier_family_name' => 'Martin', 'contact_metier_job_title' => 'Directrice', 'contact_metier_email' => 'autre@saint-exemple.fr', 'contact_metier_phone_number' => '0467000000' })

      expect(editor_delegation_request.contact_metier(campaign_data: {})).to include('contact_metier_email' => 'metier@editeur.fr', 'contact_metier_given_name' => 'Camille')
      expect(editor_delegation_request.contact_metier_missing?(campaign_data: {})).to be(false)
    end
  end
end
