RSpec.describe MESRI::StudentStatus::BuildResource, type: :build_resource do
  subject { instance }

  let(:instance) { described_class.call(response:) }

  let(:response) do
    instance_double(Net::HTTPOK, body:)
  end

  context 'when it is from a call with ine param' do
    let(:body) { read_payload_file('mesri/student_status/with_ine_valid_response.json') }

    it { is_expected.to be_a_success }

    describe 'resource' do
      subject { instance.bundled_data.data.to_h }

      it do
        expect(subject).to eq(
          {
            ine: '1234567890G',
            identite: {
              nom_naissance: 'Dupont',
              prenom: 'Jean',
              date_naissance: '2000-01-01'
            },
            admissions: [
              {
                date_debut: '2020-07-01',
                date_fin: '2021-08-31',
                est_inscrit: true,
                regime_formation: {
                  libelle: 'formation initiale',
                  code: 'RF1'
                },
                code_cog_insee_commune: '75113',
                etablissement_etudes: {
                  uai: '0751967F',
                  nom: 'UFR ECONOMIE UNIVERSITE PARIS 1 (75634)'
                },
                formation: {
                  cursus: { code: 'L', libelle: 'Licence' },
                  diplome: { code: '2300013', type: 'SISE', libelle: 'SOCIOLOGIE' },
                  annee_formation: 2
                }
              }
            ]
          }
        )
      end
    end
  end

  context 'when the regime label is known' do
    let(:body) { read_payload_file('mesri/student_status/with_ine_valid_response.json') }

    it 'does not track anything' do
      expect(MonitoringService.instance).not_to receive(:track_with_added_context)

      subject
    end
  end

  context 'when the regime label is unknown' do
    let(:body) do
      payload = JSON.parse(read_payload_file('mesri/student_status/with_ine_valid_response.json'))
      payload['inscriptions'].first['regime'] = 'Formation initiale hors apprentissage'
      payload.to_json
    end

    before do
      allow(MonitoringService.instance).to receive(:track_with_added_context)
    end

    it { is_expected.to be_a_success }

    it 'returns the label with a null code' do
      expect(subject.bundled_data.data.admissions.first[:regime_formation]).to eq(
        libelle: 'Formation initiale hors apprentissage',
        code: nil
      )
    end

    it 'tracks the unknown label' do
      subject

      expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
        'warning',
        '[MESRI] Unknown training regime label',
        { regime: 'Formation initiale hors apprentissage' }
      )
    end
  end

  describe 'formation' do
    subject(:formation) { instance.bundled_data.data.admissions.first[:formation] }

    let(:body) do
      payload = JSON.parse(read_payload_file('mesri/student_status/with_ine_valid_response.json'))
      payload['inscriptions'].first.merge!(inscription_formation)
      payload.to_json
    end

    let(:empty_formation) do
      {
        cursus: { code: nil, libelle: nil },
        diplome: { code: nil, type: nil, libelle: nil },
        annee_formation: nil
      }
    end

    before do
      allow(MonitoringService.instance).to receive(:track_with_added_context)
    end

    context 'when the provider leaves the three fields empty, as the preprod does' do
      let(:inscription_formation) { { 'cursus' => '', 'diplome' => '', 'niveauDiplome' => '' } }

      it 'returns every key with null leaves without tracking anything' do
        expect(formation).to eq(empty_formation)
        expect(MonitoringService.instance).not_to have_received(:track_with_added_context)
      end
    end

    context 'when the provider does not send the fields at all' do
      let(:body) do
        payload = JSON.parse(read_payload_file('mesri/student_status/with_ine_valid_response.json'))
        payload['inscriptions'].first.except!('cursus', 'diplome', 'niveauDiplome')
        payload.to_json
      end

      it 'returns every key with null leaves' do
        expect(formation).to eq(empty_formation)
      end
    end

    context 'when the cursus is empty but the diploma and year are filled' do
      let(:inscription_formation) { { 'cursus' => '', 'diplome' => '4000115', 'niveauDiplome' => '01' } }

      it 'exposes each field on its own, including a closed SISE code' do
        expect(formation).to eq(
          cursus: { code: nil, libelle: nil },
          diplome: { code: '4000115', type: 'SISE', libelle: 'CHIMIE DES BIOMOLECULES : SYNTHESE, STRUCTURE ET REACTIVITE' },
          annee_formation: 1
        )
      end
    end

    context 'when the diploma is a MEFSTAT11 code' do
      let(:inscription_formation) { { 'cursus' => 'M', 'diplome' => '23830034403', 'niveauDiplome' => '2' } }

      it 'does not track anything' do
        formation

        expect(MonitoringService.instance).not_to have_received(:track_with_added_context)
      end

      it 'reads its libelle from the MEFSTAT11 table, without cross-checking the cursus' do
        expect(formation).to eq(
          cursus: { code: 'M', libelle: 'Master' },
          diplome: { code: '23830034403', type: 'MEFSTAT11', libelle: 'TLEPRO METIERS DE LA SECURITE' },
          annee_formation: 2
        )
      end
    end

    context 'when the diploma code is well formed but absent from the BCN tables' do
      let(:inscription_formation) { { 'diplome' => '9999999' } }

      it 'returns the code without libelle and tracks it' do
        expect(formation[:diplome]).to eq(code: '9999999', type: 'SISE', libelle: nil)
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          'warning', '[MESRI] Diploma code missing from BCN nomenclature', { diplome: '9999999', type: 'SISE' }
        )
      end
    end

    context 'when the diploma code is ambiguous in the BCN table' do
      let(:inscription_formation) { { 'diplome' => '44110099901' } }

      it 'returns the code without libelle and tracks it' do
        expect(formation[:diplome]).to eq(code: '44110099901', type: 'MEFSTAT11', libelle: nil)
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          'warning', '[MESRI] Diploma code missing from BCN nomenclature', { diplome: '44110099901', type: 'MEFSTAT11' }
        )
      end
    end

    context 'when the provider sends numbers instead of strings' do
      let(:inscription_formation) { { 'diplome' => 2_300_013, 'niveauDiplome' => 2 } }

      it 'reads them as their string value' do
        expect(formation[:diplome]).to eq(code: '2300013', type: 'SISE', libelle: 'SOCIOLOGIE')
        expect(formation[:annee_formation]).to eq(2)
      end
    end

    context 'when the cursus code is unknown' do
      let(:inscription_formation) { { 'cursus' => 'H' } }

      it 'keeps the code with a null libelle and tracks it' do
        expect(formation[:cursus]).to eq(code: 'H', libelle: nil)
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          'warning', '[MESRI] Unknown cursus code', { cursus: 'H' }
        )
      end
    end

    context 'when the diploma code has an unexpected length' do
      let(:inscription_formation) { { 'diplome' => '12345' } }

      it 'keeps the code without type nor libelle and tracks it' do
        expect(formation[:diplome]).to eq(code: '12345', type: nil, libelle: nil)
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          'warning', '[MESRI] Diploma code with unexpected length', { diplome: '12345' }
        )
      end
    end

    context 'when the year is not numeric' do
      let(:inscription_formation) { { 'niveauDiplome' => 'A1' } }

      it 'returns a null year and tracks it' do
        expect(formation[:annee_formation]).to be_nil
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          'warning', '[MESRI] Non numeric niveauDiplome', { niveau_diplome: 'A1' }
        )
      end
    end
  end

  context 'when it is from a call with civility params' do
    let(:body) { read_payload_file('mesri/student_status/with_civility_valid_response.json') }

    it { is_expected.to be_a_success }

    describe 'resource' do
      subject { instance.bundled_data.data.to_h }

      it do
        expect(subject).to eq(
          {
            ine: nil,
            identite: {
              nom_naissance: 'Dupont',
              prenom: 'Jean',
              date_naissance: '2000-01-01'
            },
            admissions: [
              {
                date_debut: '2020-07-01',
                date_fin: '2021-08-31',
                est_inscrit: true,
                regime_formation: {
                  libelle: 'formation initiale',
                  code: 'RF1'
                },
                code_cog_insee_commune: '75113',
                etablissement_etudes: {
                  uai: '0751967F',
                  nom: 'UFR ECONOMIE UNIVERSITE PARIS 1 (75634)'
                },
                formation: {
                  cursus: { code: 'L', libelle: 'Licence' },
                  diplome: { code: '2300013', type: 'SISE', libelle: 'SOCIOLOGIE' },
                  annee_formation: 2
                }
              }
            ]
          }
        )
      end
    end
  end
end
