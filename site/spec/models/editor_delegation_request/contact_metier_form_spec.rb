RSpec.describe EditorDelegationRequest::ContactMetierForm do
  let(:with_editor_email) { create(:editor_delegation_request, contact_metier_email: 'metier@editeur.fr', signatory_contact_metier: { 'contact_metier_email' => 'ancien@saint-exemple.fr', 'contact_metier_given_name' => 'Camille' }) }
  let(:without_contact) { create(:editor_delegation_request, signatory_contact_metier: { 'contact_metier_email' => 'nouveau@saint-exemple.fr', 'contact_metier_given_name' => 'Camille' }) }

  it 'prefills the shared contact with the values an establishment still uses, not one the editor values replace' do
    form = described_class.for([with_editor_email, without_contact], campaign_data: {})

    expect(form.contact_metier_email).to eq('nouveau@saint-exemple.fr')
    expect(form.contact_metier_given_name).to eq('Camille')
  end

  it 'asks every field one of the establishments misses' do
    form = described_class.for([with_editor_email, without_contact], campaign_data: {})

    expect(form.fields).to include('contact_metier_email', 'contact_metier_phone_number')
  end

  it 'prefills the shared contact from a single person, never mixing the values of two establishments' do
    email_only = create(:editor_delegation_request, siret: '21340172200011', contact_metier_given_name: 'Alice', contact_metier_family_name: 'Durand', contact_metier_job_title: 'Directrice', contact_metier_phone_number: '0111111111', signatory_contact_metier: { 'contact_metier_email' => 'alice@saint-exemple.fr' })
    whole_contact = create(:editor_delegation_request, siret: '21340172200029', signatory_contact_metier: { 'contact_metier_given_name' => 'Bob', 'contact_metier_family_name' => 'Martin', 'contact_metier_job_title' => 'Directeur', 'contact_metier_email' => 'bob@saint-exemple.fr', 'contact_metier_phone_number' => '0222222222' })

    form = described_class.for([email_only, whole_contact], campaign_data: {})

    expect(form.contact_metier_email).to eq('bob@saint-exemple.fr')
    expect(form.contact_metier_given_name).to eq('Bob')
  end
end
