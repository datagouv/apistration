RSpec.describe DGFIP::LiensCapitalistiques::BuildResource, type: :build_resource do
  subject(:builder) { described_class.call(response:) }

  let(:response) { instance_double(Net::HTTPOK, body:) }
  let(:resource) { builder.bundled_data.data }

  context 'with all cerfas' do
    let(:body) do
      read_payload_file('dgfip/liasses_fiscales/liens_capitalistiques.json')
    end

    it { is_expected.to be_a_success }

    it do
      expect(resource.to_h).to eq(
        {
          capital: {
            actionnaires: [
              {
                type: 'personne_morale',
                pourcentage: 51.0,
                nombre_parts: 510,
                attributs: {
                  siren: '110001013',
                  denomination: 'GOUVERNEMENT PREMIER MINISTRE',
                  complement_denomination: nil,
                  forme_juridique: 'NS'
                },
                adresse: {
                  numero: '0057',
                  voie: 'RUE DE VARENNE',
                  lieu_dit_hameau: nil,
                  code_postal: '75007',
                  ville: 'PARIS',
                  pays: 'FR'
                }
              },
              {
                type: 'personne_physique',
                pourcentage: 24.0,
                nombre_parts: 240,
                attributs: {
                  civilite: 'M',
                  nom_patronymique_et_prenoms: 'CHIRAC Jacques',
                  nom_marital: 'NS',
                  date_naissance: {
                    annee: '1932',
                    mois: '11',
                    jour: '29'
                  },
                  ville_naissance: 'PARIS',
                  departement_naissance: '75005',
                  pays_naissance: 'FR'
                },
                adresse: {
                  numero: '0055',
                  voie: 'RUE DU FAUBOURG-SAINT-HONORE',
                  lieu_dit_hameau: nil,
                  code_postal: '75008',
                  ville: 'PARIS',
                  pays: 'FR'
                }
              },
              {
                type: 'personne_physique',
                pourcentage: 25.0,
                nombre_parts: 250,
                attributs: {
                  civilite: 'M',
                  nom_patronymique_et_prenoms: 'MITTERRAND Francois',
                  nom_marital: 'NS',
                  date_naissance: {
                    annee: '1916',
                    mois: '10',
                    jour: '26'
                  },
                  ville_naissance: 'JARNAC',
                  departement_naissance: '16200',
                  pays_naissance: 'FR'
                },
                adresse: {
                  numero: '0126',
                  voie: 'RUE DE L\'UNIVERSITE',
                  lieu_dit_hameau: nil,
                  code_postal: '75007',
                  ville: 'PARIS',
                  pays: nil
                }
              }
            ],
            repartition: {
              personnes_physiques: {
                total_actions: 490,
                nombre: 2
              },
              personnes_morales: {
                total_actions: 510,
                nombre: 1
              }
            },
            depose_neant: false
          },
          participations: {
            filiales: [
              {
                siren: '130007669',
                denomination: 'ANSII',
                complement_denomination: nil,
                forme_juridique: 'SA',
                pourcentage_detention: 42.0,
                adresse: {
                  numero: '0051 BOULEVARD DE LA TOUR-MAUBOURG',
                  voie: nil,
                  lieu_dit_hameau: nil,
                  code_postal: '75007',
                  ville: 'PARIS',
                  pays: nil
                }
              }
            ],
            nombre_filiales: 1,
            depose_neant: false
          }
        }
      )
    end
  end

  context 'when some fields are not filled for every shareholder or subsidiary' do
    let(:payload) { JSON.parse(read_payload_file('dgfip/liasses_fiscales/liens_capitalistiques.json')) }
    let(:body) { payload.to_json }

    let(:personnes_morales) { attributs_of('personne_morale') }
    let(:personnes_physiques) { attributs_of('personne_physique') }
    let(:filiales) { resource.participations[:filiales] }

    def attributs_of(type)
      resource.capital[:actionnaires].select { |actionnaire| actionnaire[:type] == type }.pluck(:attributs)
    end

    def donnees(imprime)
      payload['declarations'].find { |declaration| declaration['numero_imprime'] == imprime }['imprime']['donnees']
    end

    def fill(imprime, code_nref, valeurs_by_indice)
      donnees(imprime).reject! { |donnee| donnee['code_nref'] == code_nref }

      valeurs_by_indice.each do |indice, valeur|
        donnees(imprime) << { 'code_nref' => code_nref, 'valeurs' => { 'indiceRepetition' => indice.to_s, 'valeur' => valeur } }
      end
    end

    it 'gives the SIREN to the company which declared it' do
      fill('2059F', '304857', 1 => 'FOREIGN COMPANY', 2 => 'FRENCH COMPANY')
      fill('2059F', '304859', 2 => '110001013')

      expect(personnes_morales.pluck(:denomination, :siren)).to eq([['FOREIGN COMPANY', nil], ['FRENCH COMPANY', '110001013']])
    end

    it 'gives the married name to the person who declared it' do
      fill('2059F', '304869', 2 => 'MARRIED NAME')

      expect(personnes_physiques.pluck(:nom_patronymique_et_prenoms, :nom_marital)).to eq([['CHIRAC Jacques', nil], ['MITTERRAND Francois', 'MARRIED NAME']])
    end

    it 'keeps the last company when it has no SIREN' do
      fill('2059F', '304857', 1 => 'FRENCH COMPANY', 2 => 'FOREIGN COMPANY')

      expect(personnes_morales.pluck(:denomination, :siren)).to eq([['FRENCH COMPANY', '110001013'], ['FOREIGN COMPANY', nil]])
    end

    it 'keeps companies when none has a SIREN' do
      fill('2059F', '304859', {})

      expect(personnes_morales.pluck(:denomination, :siren)).to eq([['GOUVERNEMENT PREMIER MINISTRE', nil]])
    end

    it 'keeps the last subsidiary when it has no SIREN' do
      fill('2059G', '304958', 1 => 'FRENCH SUBSIDIARY', 2 => 'FOREIGN SUBSIDIARY')

      expect(filiales.pluck(:denomination, :siren)).to eq([['FRENCH SUBSIDIARY', '130007669'], ['FOREIGN SUBSIDIARY', nil]])
    end

    it 'does not list a subsidiary for a row left empty' do
      fill('2059G', '304958', 1 => 'FIRST SUBSIDIARY', 3 => 'THIRD SUBSIDIARY')
      fill('2059G', '304960', 1 => '130007669', 3 => '110001013')

      expect(filiales.pluck(:denomination, :siren)).to eq([['FIRST SUBSIDIARY', '130007669'], ['THIRD SUBSIDIARY', '110001013']])
    end
  end

  context 'when one cerfa is missing' do
    let(:body) do
      data = JSON.parse(read_payload_file('dgfip/liasses_fiscales/liens_capitalistiques.json'))

      data['declarations'].delete_if { |declaration| declaration['numero_imprime'] == %w[2059F 2059G].sample }

      data.to_json
    end

    it { is_expected.to be_a_success }
  end
end
