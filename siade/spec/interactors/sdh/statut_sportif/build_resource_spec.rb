RSpec.describe SDH::StatutSportif::BuildResource, type: :build_resource do
  subject(:instance) { described_class.call(response:) }

  let(:response) { instance_double(Net::HTTPOK, body:) }
  let(:body) { read_payload_file('sdh/statut_sportif/found.json') }

  around { |example| Timecop.freeze(Date.new(2026, 6, 1)) { example.run } }

  it { is_expected.to be_a_success }

  describe 'resource' do
    subject { instance.bundled_data.data.to_h }

    it do
      expect(subject).to eq(
        {
          identite: {
            nom_naissance: 'DUPONT',
            nom_usage: 'DUPONT',
            prenoms: 'Thomas',
            date_naissance: '1990-06-15',
            sexe: 'M'
          },
          est_sportif_de_haut_niveau: true,
          a_ete_sportif_de_haut_niveau: true,
          informations_statut: {
            periode: {
              date_debut_statut: '2026-01-01',
              date_fin_statut: '2026-12-31'
            },
            federation: {
              code_federation: '68',
              nom_federation: 'Fédération Française de Vol Libre',
              nom_court_federation: 'VOL LIBRE'
            },
            etablissement: {
              code_etablissement: '980',
              nom_etablissement: 'MRP OCCITANIE-MONTPELLIER'
            },
            region: {
              code_region: '76',
              nom_region: 'Occitanie'
            },
            categorie: {
              code_categorie: '4',
              nom_categorie: 'Elite',
              valeur: '128'
            },
            sportif_de_haut_niveau: true
          },
          informations_statuts_precedents: [
            {
              fiche: 861_867,
              periode: {
                date_debut_statut: '2025-01-01',
                date_fin_statut: '2025-12-31'
              },
              federation: {
                code_federation: '68',
                nom_federation: 'Fédération Française de Vol Libre',
                nom_court_federation: 'VOL LIBRE'
              },
              etablissement: {
                code_etablissement: '980',
                nom_etablissement: 'MRP OCCITANIE-MONTPELLIER'
              },
              region: {
                code_region: '76',
                nom_region: 'Occitanie'
              },
              categorie: {
                code_categorie: '4',
                nom_categorie: 'Elite',
                valeur: '128'
              },
              sportif_de_haut_niveau: true
            }
          ]
        }
      )
    end
  end

  describe 'resource without current statut' do
    subject { instance.bundled_data.data.to_h }

    let(:identite) do
      {
        nom_naissance: 'DUPONT',
        nom_usage: 'DUPONT',
        prenoms: 'Thomas',
        date_naissance: '1990-06-15',
        sexe: 'M'
      }
    end

    let(:informations_statut_with_every_key_null) do
      {
        periode: { date_debut_statut: nil, date_fin_statut: nil },
        federation: { code_federation: nil, nom_federation: nil, nom_court_federation: nil },
        etablissement: { code_etablissement: nil, nom_etablissement: nil },
        region: { code_region: nil, nom_region: nil },
        categorie: { code_categorie: nil, nom_categorie: nil, valeur: nil },
        sportif_de_haut_niveau: nil
      }
    end

    context 'when the person was a high-level athlete but no longer is' do
      let(:body) { read_payload_file('sdh/statut_sportif/former_athlete.json') }

      it 'keeps every key of informations_statut, set to null, and lists the past statut' do
        expect(subject).to eq(
          {
            identite:,
            est_sportif_de_haut_niveau: false,
            a_ete_sportif_de_haut_niveau: true,
            informations_statut: informations_statut_with_every_key_null,
            informations_statuts_precedents: [
              {
                fiche: 861_867,
                periode: { date_debut_statut: '2025-01-01', date_fin_statut: '2025-12-31' },
                federation: {
                  code_federation: '68',
                  nom_federation: 'Fédération Française de Vol Libre',
                  nom_court_federation: 'VOL LIBRE'
                },
                etablissement: { code_etablissement: '980', nom_etablissement: 'MRP OCCITANIE-MONTPELLIER' },
                region: { code_region: '76', nom_region: 'Occitanie' },
                categorie: { code_categorie: '4', nom_categorie: 'Elite', valeur: '128' },
                sportif_de_haut_niveau: true
              }
            ]
          }
        )
      end
    end

    context 'when the person was never on a ministerial list' do
      let(:body) { read_payload_file('sdh/statut_sportif/never_listed.json') }

      it 'keeps every key of informations_statut, set to null, with no past statut' do
        expect(subject).to eq(
          {
            identite:,
            est_sportif_de_haut_niveau: false,
            a_ete_sportif_de_haut_niveau: false,
            informations_statut: informations_statut_with_every_key_null,
            informations_statuts_precedents: []
          }
        )
      end
    end
  end
end
