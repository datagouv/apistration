RSpec.describe MI::SIAF::Associations, type: :retriever_organizer do
  subject { described_class.call(params:, operation_id: 'api_entreprise_v3_mi_siaf_associations', recipient: '13002526500013') }

  let(:params) do
    {
      siren_or_siret_or_rna: siaf_association_rna_id
    }
  end

  let(:association) { subject.bundled_data.data }

  def stub_association_with(attributes)
    payload = JSON.parse(read_payload_file('mi/siaf/associations/valid.json'))
    payload.deep_merge!(attributes)

    stub_siaf_association(body: payload.to_json)
  end

  describe 'with a known association' do
    before do
      stub_siaf_association
    end

    it { is_expected.to be_a_success }

    it 'serves the blocks the referential does not feed yet empty, so that the signature stays when they are fed' do
      expect(association.to_h).to include(
        periodes_utilite_publique: [],
        periodes_grande_capacite_juridique: [],
        union: { type: nil, date_entree: nil, associations_membres: [] },
        dirigeants: [],
        beneficiaires_effectifs: [],
        personnes_morales_liees: { fondees: [], siegeant: [] },
        etablissements: [],
        patrimoine: { liberalites: [], biens_immobiliers: [] },
        conformite_comptable: { en_regle: nil, exercices_transmis: [] }
      )
      expect(association.identite).to include(association_etrangere: nil, adresse_siege_etranger: nil, cloture_exercice: { jour: nil, mois: nil })
    end

    it 'deduces the siren from the siret' do
      expect(association.identifiants).to eq(rna: 'W442001747', siren: '388916678', siret_siege: '38891667800039')
    end

    it 'names the instructing department' do
      expect(association.service_instructeur).to eq(code: '44', libelle: 'Loire-Atlantique')
    end

    it 'serves the head office address on a single line, without the RNA empty field markers' do
      expect(association.identite[:adresse_siege]).to eq(
        adresse_complete: '19 av du Clos du Cens 44300 Nantes',
        complement: nil,
        numero_voie: '19',
        type_voie: 'AV',
        libelle_voie: 'du Clos du Cens',
        distribution: nil,
        code_insee: '44109',
        code_postal: '44300',
        commune: 'Nantes'
      )
    end

    it 'serves the contact details' do
      expect(association.identite).to include(courriel: 'contact@association-exemple.fr', telephone: '+33102030405')
    end

    it 'serves no dissolution date for an active association' do
      expect(association.identite).to include(etat: { statut: 'Active', date_effet: Date.new(1981, 1, 16), liquidateur: { nom: nil, prenom: nil } }, date_creation: Date.new(1981, 1, 16), date_dissolution: nil)
    end

    it 'serves the Waldec social object without its double spaces' do
      expect(association.activites[:objet_social1]).to eq(code: '011020', libelle: 'Athlétisme (triathlon, pentathlon, footing, jogging)')
    end

    it 'dates the last update' do
      expect(association.date_derniere_mise_a_jour).to eq(Date.new(2026, 12, 5))
    end
  end

  describe 'with a dissolved association' do
    before do
      stub_association_with('state' => 'Dissoute', 'stateEffectiveAt' => '2024-11-08T00:00:00.000Z')
    end

    it 'serves the date it was dissolved' do
      expect(association.identite).to include(etat: { statut: 'Dissoute', date_effet: Date.new(2024, 11, 8), liquidateur: { nom: nil, prenom: nil } }, date_dissolution: Date.new(2024, 11, 8))
    end
  end

  describe 'with an association the referential gives the placeholder siret 00000000000000' do
    before do
      stub_association_with('siret' => '00000000000000')
    end

    it 'serves null identifiers from Sirene' do
      expect(association.identifiants).to include(siren: nil, siret_siege: nil)
    end
  end

  describe 'with an association whose instructing department is unknown to the referential' do
    before do
      stub_association_with('department' => nil)
    end

    it 'serves the instructing department with null values' do
      expect(association.service_instructeur).to eq(code: nil, libelle: nil)
    end
  end

  describe 'with an association without siret nor contact details' do
    before do
      stub_association_with('siret' => nil, 'email' => '', 'phone' => nil)
    end

    it 'serves null identifiers from Sirene and null contact details' do
      expect(association.identifiants).to include(siren: nil, siret_siege: nil)
      expect(association.identite).to include(courriel: nil, telephone: nil)
    end
  end

  describe 'with an address carrying a locality, a repetition index and a complement' do
    before do
      stub_association_with(
        'address' => {
          'oneLine' => "5 place de l'Église\n_Le Bourg\n49520 Segré",
          'rnaAddress' => {
            'rnaAddress' => {
              'complement' => 'Mairie',
              'numvoie' => '5',
              'repetition' => 'B',
              'distrib' => '_Le Bourg'
            }
          }
        }
      )
    end

    it 'keeps the locality without its marker, and appends the repetition index to the number' do
      expect(association.identite[:adresse_siege]).to include(
        adresse_complete: "5 place de l'Église Le Bourg 49520 Segré",
        complement: 'Mairie',
        numero_voie: '5B',
        distribution: 'Le Bourg'
      )
    end
  end

  describe 'with an address the referential no longer structures as an RNA address' do
    before do
      allow(MonitoringService.instance).to receive(:track_with_added_context)

      stub_association_with('address' => { 'rnaAddress' => nil })
    end

    it 'still serves the address on a single line, and warns that its structure changed' do
      expect(association.identite[:adresse_siege]).to include(adresse_complete: '19 av du Clos du Cens 44300 Nantes', commune: nil)
      expect(MonitoringService.instance).to have_received(:track_with_added_context).with('warning', '[SIAF] Association address without its RNA structure', hash_including(rna: 'W442001747'))
    end
  end

  describe 'with an unknown association' do
    let(:params) do
      {
        siren_or_siret_or_rna: non_existing_rna_id
      }
    end

    before do
      stub_siaf_association_not_found
    end

    it { is_expected.to be_a_failure }

    its(:errors) { is_expected.to include(instance_of(NotFoundError)) }
  end

  describe 'invalid params' do
    let(:params) do
      {
        siren_or_siret_or_rna: invalid_rna_id
      }
    end

    it { is_expected.to be_a_failure }
  end
end
