require 'rails_helper'

RSpec.describe PrefillDataProtectionOfficersJob do
  let(:campaign) { create(:editor_delegation_campaign, :imported) }
  let(:designation) { { 'Moyen contact DPO email' => 'dpo@mairie.fr', 'Moyen contact DPO téléphone' => '144556677' } }

  def request_for(siret, **attributes)
    create(:editor_delegation_request, editor_delegation_campaign: campaign, siret:, **attributes)
  end

  def designation_query_for?(siren)
    ->(request) { Rack::Utils.parse_query(request.uri.query)['SIREN organisme désignant__exact'] == siren }
  end

  def stub_designations(siren, designations, status: 200)
    stub_request(:get, /\A#{Regexp.escape(CnilDataProtectionOfficersClient::DATA_URL)}/)
      .with(&designation_query_for?(siren))
      .to_return(status:, headers: { 'Content-Type' => 'application/json' }, body: { data: designations }.to_json)
  end

  def lookups_of(siren)
    a_request(:get, /\A#{Regexp.escape(CnilDataProtectionOfficersClient::DATA_URL)}/).with(&designation_query_for?(siren))
  end

  before do
    stub_datapass_referential
    Rails.cache.clear
  end

  it 'fills the DPO each SIREN declared to the CNIL and marks it as taken from the CNIL' do
    stub_designations('217500016', [designation])
    stub_designations('130025265', [designation.merge('Moyen contact DPO email' => 'dpo@etat.fr')])
    head_office = request_for('21750001600019')
    branch = request_for('21750001600027')
    other_organization = request_for('13002526500013')

    described_class.perform_now(campaign)

    [head_office, branch].each do |request|
      expect(request.reload).to have_attributes(
        delegue_protection_donnees_email: 'dpo@mairie.fr',
        delegue_protection_donnees_phone_number: '0144556677',
        data_protection_officer_from_cnil: true
      )
    end
    expect(other_organization.reload).to have_attributes(delegue_protection_donnees_email: 'dpo@etat.fr', data_protection_officer_from_cnil: true)
  end

  it 'keeps a DPO given by the file, even without email, and does not look it up' do
    stub_designations('217500016', [designation])
    stub_designations('130025265', [designation])
    with_email = request_for('21750001600019', imported_data: { 'delegue_protection_donnees_email' => 'dpo@fichier.fr' })
    phone_only = request_for('13002526500013', imported_data: { 'delegue_protection_donnees_phone_number' => '0611223344' })

    described_class.perform_now(campaign)

    expect(with_email.reload).to have_attributes(delegue_protection_donnees_email: 'dpo@fichier.fr', data_protection_officer_from_cnil: false)
    expect(phone_only.reload).to have_attributes(delegue_protection_donnees_email: nil, delegue_protection_donnees_phone_number: '0611223344', data_protection_officer_from_cnil: false)
    expect(lookups_of('217500016')).not_to have_been_made
    expect(lookups_of('130025265')).not_to have_been_made
  end

  it 'leaves alone a request already submitted or replaced by a habilitation of the client' do
    stub_designations('217500016', [designation])
    stub_designations('130025265', [designation])
    submitted = request_for('21750001600019', submitted_at: Time.current)
    superseded = request_for('13002526500013', superseded_at: Time.current)

    described_class.perform_now(campaign)

    expect([submitted.reload, superseded.reload]).to all(have_attributes(delegue_protection_donnees_email: nil, data_protection_officer_from_cnil: false))
  end

  it 'leaves the DPO missing when the CNIL has none, an unusable email, or cannot be reached, without retrying' do
    stub_designations('217500016', [])
    stub_designations('130025265', [designation.merge('Moyen contact DPO email' => 'dpo@etat.fr;rgpd@etat.fr')])
    stub_designations('356000000', [], status: 503)
    unknown = request_for('21750001600019')
    invalid = request_for('13002526500013')
    unreachable = [request_for('35600000000048'), request_for('35600000009075')]

    expect { described_class.perform_now(campaign) }.not_to have_enqueued_job(described_class)

    expect([unknown, invalid, *unreachable].map(&:reload)).to all(have_attributes(delegue_protection_donnees_email: nil, data_protection_officer_from_cnil: false))
    expect(lookups_of('356000000')).to have_been_made.once
  end

  it 'forgets the CNIL DPO when a reimport replaces the data of the request, until it runs again' do
    stub_designations('217500016', [designation])
    request = request_for('21750001600019')
    described_class.perform_now(campaign)
    expect(request.reload).to have_attributes(delegue_protection_donnees_email: 'dpo@mairie.fr', data_protection_officer_from_cnil: true)

    request.update!(imported_data: { 'contact_metier_email' => 'metier@mairie.fr' })

    expect(request.reload).to have_attributes(delegue_protection_donnees_email: nil, data_protection_officer_from_cnil: false)
    described_class.perform_now(campaign)
    expect(request.reload).to have_attributes(delegue_protection_donnees_email: 'dpo@mairie.fr', data_protection_officer_from_cnil: true)
  end
end
