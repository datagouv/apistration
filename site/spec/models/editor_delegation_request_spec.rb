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
end
