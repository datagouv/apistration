RSpec.describe EndpointVersions do
  def old_versions(api, uid)
    described_class.find(api, uid).old.map { |version| [version.uid, version.name] }
  end

  it 'follows the chain of versions down to the oldest one' do
    expect(old_versions('particulier', 'cnous/statut_etudiant_boursier')).to eq([
      ['cnous/statut_etudiant_boursier_v4', 'v4'],
      ['cnous/statut_etudiant_boursier_v3', 'v3'],
      ['cnous/v2/statut_etudiant_boursier', 'v2']
    ])
  end

  it 'finds an old version the new one names, without a link back' do
    expect(old_versions('entreprise', 'insee/etablissements')).to eq([['insee/etablissements_v3', 'v3']])
  end

  it 'finds an old version naming the new one, without a link back' do
    expect(old_versions('entreprise', 'djepva/associations')).to include(['ministere_interieur/rna', 'v3'])
  end

  it 'tells apart two versions served by the same controller' do
    versions = described_class.find('entreprise', 'insee/etablissements')
    controller = 'api_entreprise/v3_and_more/insee/etablissements'

    expect(versions.matching(controller, 'v3').uid).to eq('insee/etablissements_v3')
    expect(versions.matching(controller, 'v4').uid).to eq('insee/etablissements')
  end

  it 'counts the calls made with an INE or FranceConnect as calls to the version' do
    versions = described_class.find('particulier', 'cnous/statut_etudiant_boursier')
    matched = %w[ine france_connect].map { |modality| versions.matching("api_particulier/v3_and_more/cnous/etudiant_boursier_with_#{modality}", 'v4')&.uid }

    expect(matched).to all(eq('cnous/statut_etudiant_boursier_v4'))
  end

  it 'offers only the sheets replacing an older version' do
    uids = described_class.replacing('entreprise').map(&:uid)

    expect(uids).to include('insee/etablissements')
    expect(uids).not_to include('insee/etablissements_v3')
  end
end
