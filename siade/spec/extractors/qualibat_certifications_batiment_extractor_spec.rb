RSpec.describe QUALIBATCertificationsBatimentExtractor, type: :extractor do
  describe '#perform' do
    subject(:extract) { described_class.new(pdf_content).perform }

    let(:pdf_content) { Rails.root.join(pdf_path).read }
    let(:pdf_path) { "spec/fixtures/pdfs/qualibat_certifications_batiment/#{filename}.pdf" }

    context 'with valid files' do
      YAML.load(ERB.new(Rails.root.join('spec/support/qualibat_certifications_batiment_extractor_tests.yml.erb').read).result(binding), permitted_classes: [Date, Symbol]).each do |test|
        context test[:name].to_s do
          let(:filename) { test[:filename] }

          it { is_expected.to eq(test[:data]) }
        end
      end

      %w[
        certifications_2_pages_rge_4e_page
        certifications_2_pages_with_annexes
        certifications_and_special_page
        certifications_2_pages_rge_2_pages
      ].each do |kind|
        describe "#{kind} validity" do
          let(:filename) { kind }

          it do
            expect {
              extract
            }.not_to raise_error
          end
        end
      end
    end

    context 'when a page has no extractable text' do
      let(:filename) { 'one_page_with_blank_page' }

      it 'ignores the blank page and extracts the certifications of the other pages' do
        expect(extract[:entity][:certifications]).to contain_exactly(
          hash_including(code: '5111'),
          hash_including(code: '5211')
        )
      end
    end

    context 'when the first page has no extractable text' do
      let(:filename) { 'blank_page_then_one_page' }
      let(:same_certificate_without_blank_page) do
        described_class.new(Rails.root.join(pdf_path.sub(filename, 'one_page')).read).perform
      end

      it 'reads the dates, insurances and certifications from the next page' do
        expect(extract).to eq(same_certificate_without_blank_page)
      end
    end

    context 'when the first page prints both dates on one line, in a font whose accents are misread' do
      let(:filename) { 'first_page_with_misread_accents' }

      it 'reads the emission date and the end of validity date' do
        expect(extract).to include(
          date_emission: Date.new(2023, 10, 17),
          date_fin_validite: Date.new(2024, 11, 16)
        )
      end
    end

    context 'when the text layout differs from the known certificates' do
      let(:pdf_content) do
        generate_pdf(
          [
            { text: 'CERTIFICAT QUALIBAT' },
            { text: "ÉDITÉ  LE  17/03/2023     VALABLE  JUSQU'AU  02/04/2024" },
            { text: 'Assurance  Responsabilité Travaux' },
            { text: 'SMA  SA  12345' },
            { text: 'Assurance  Responsabilité Civile' },
            { text: 'GROUPAMA  67890' },
            { text: "Date d'attribution" },
            { text: 'Certification 03/04/2020', x: 80 },
            { text: '5111', size: 7, rise: -2, same_line: true }
          ]
        )
      end

      it 'reads the emission date printed before the end of validity date' do
        expect(extract).to include(date_emission: Date.new(2023, 3, 17), date_fin_validite: Date.new(2024, 4, 2))
      end

      it 'reads insurances whose words are separated by several spaces' do
        expect(extract[:entity]).to include(
          assurance_responsabilite_travaux: { nom: 'SMA SA', identifiant: '12345' },
          assurance_responsabilite_civile: { nom: 'GROUPAMA', identifiant: '67890' }
        )
      end

      it 'reads a certification code printed smaller and lower than its line' do
        expect(extract[:entity][:certifications].pluck(:code)).to eq(%w[5111])
      end
    end

    context 'with insurances printed on a certificate' do
      let(:pdf_content) do
        generate_pdf(
          [
            { text: 'CERTIFICAT QUALIBAT' },
            { text: "VALABLE JUSQU'AU 02/04/2024" },
            { text: 'ÉDITÉ LE 17/03/2023' },
            { text: 'Assurance Responsabilité Travaux :' },
            { text: works_insurance },
            { text: 'Assurance Responsabilité Civile :' },
            { text: civil_insurance },
            { text: 'Situation fiscale et sociale : A jour au 29/06/2023     E-mail : contact@entreprise.test' }
          ]
        )
      end

      context 'when the insurer name is one word in our list and two on the certificate' do
        let(:works_insurance) { 'AXA ASSURANCES IARD 6229032404' }
        let(:civil_insurance) { 'THELEM ASSURANCES 12345' }

        it 'reads the insurers and their policy numbers' do
          expect(extract[:entity]).to include(
            assurance_responsabilite_travaux: { nom: 'AXAASSURANCES', identifiant: 'IARD 6229032404' },
            assurance_responsabilite_civile: { nom: 'THELEMASSURANCES', identifiant: '12345' }
          )
        end
      end

      context 'when a person name and a phone number take the place of the insurers' do
        let(:works_insurance) { 'MARTIN CAMILLE' }
        let(:civil_insurance) { '01 02 03 04 05' }

        before { allow(MonitoringService.instance).to receive(:track_with_added_context) }

        it 'reports unknown insurers without them' do
          extract

          expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
            :info, '[Qualibat] No insurance name found', { assurance_value: nil }
          ).twice
        end
      end

      context 'when the insurer is unknown' do
        let(:works_insurance) { 'ASSUREUR INCONNU 999     Responsable Technique : MARTIN CAMILLE' }
        let(:civil_insurance) { 'AUTRE INCONNU 888' }

        before { allow(MonitoringService.instance).to receive(:track_with_added_context) }

        it 'reports the insurer without the contact details of the company' do
          extract

          ['ASSUREUR INCONNU 999', 'AUTRE INCONNU 888'].each do |assurance_value|
            expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
              :info, '[Qualibat] No insurance name found', { assurance_value: }
            )
          end
        end
      end
    end

    context 'when the first page has no insurance label' do
      let(:filename) { 'without_insurance_labels' }
      let(:empty_insurance) { { nom: nil, identifiant: nil } }

      before do
        allow(MonitoringService.instance).to receive(:track_with_added_context)
      end

      it 'returns the certifications with empty insurances' do
        expect(extract[:entity]).to include(
          assurance_responsabilite_travaux: empty_insurance,
          assurance_responsabilite_civile: empty_insurance,
          certifications: contain_exactly(
            hash_including(code: '5111'),
            hash_including(code: '5211')
          )
        )
      end

      it 'reports each missing insurance label' do
        extract

        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          :info,
          '[Qualibat] Insurance label not found',
          { insurance_label: 'Assurance Responsabilité Travaux' }
        )
        expect(MonitoringService.instance).to have_received(:track_with_added_context).with(
          :info,
          '[Qualibat] Insurance label not found',
          { insurance_label: 'Assurance Responsabilité Civile' }
        )
      end
    end

    context 'when a certification code is missing from the nomenclature' do
      let(:filename) { 'one_page' }
      let(:nomenclature_without_code) { Tempfile.new(['nomenclature', '.json']) }

      before do
        nomenclature = JSON.parse(File.read(QUALIBATCertificationsBatiment::CertificationsExtractor::NOMENCLATURE_PATH))
        nomenclature_without_code.write(nomenclature.reject { |entry| entry['code'] == '5211' }.to_json)
        nomenclature_without_code.flush
        stub_const('QUALIBATCertificationsBatiment::CertificationsExtractor::NOMENCLATURE_PATH', nomenclature_without_code.path)
        allow(Sentry).to receive(:capture_message)
      end

      after { nomenclature_without_code.close! }

      it 'returns the certification with its code and without label' do
        expect(extract[:entity][:certifications]).to include(
          code: '5211',
          nom: nil,
          rge: false,
          date_attribution: Date.new(2020, 4, 3)
        )
      end

      it 'keeps the certifications known by the nomenclature' do
        expect(extract[:entity][:certifications].pluck(:code)).to eq(%w[5111 5211])
      end

      it 'reports the unknown code to complete the nomenclature' do
        extract

        expect(Sentry).to have_received(:capture_message).with(
          '[Qualibat] Certification code missing from nomenclature',
          level: 'warning',
          fingerprint: %w[qualibat-certification-code-missing-from-nomenclature 5211]
        )
      end
    end

    context 'with invalid files' do
      context 'when the kind of an unsupported certificate is printed with several spaces' do
        let(:pdf_content) { generate_pdf([{ text: 'CERTIFICAT QUALIBAT' }, { text: 'TRAITEMENT  DES  BOIS' }]) }

        it 'refuses the certificate' do
          expect { extract }.to raise_error(QUALIBATCertificationsBatimentExtractor::PDFNotSupported)
        end
      end

      %i[
        amiante
        permeabilite_air
        metallerie_feu
        reseaux_aerauliques
        traitement_bois
        cordistes
        verification_mesures_systemes_ventilation
      ].each do |kind|
        context "when it is a '#{kind.to_s.humanize}' certificate, which does not have the same format and not all certifications" do
          let(:filename) { kind }

          it do
            expect {
              extract
            }.to raise_error(QUALIBATCertificationsBatimentExtractor::PDFNotSupported)
          end

          it 'specifies the error' do
            extract
          rescue QUALIBATCertificationsBatimentExtractor::PDFNotSupported => e
            expect(e.kind).to eq(kind)
          end
        end
      end

      context 'when the content stream restores more graphics states than it saves' do
        let(:filename) { 'unbalanced_graphics_state' }

        it 'raises an InvalidFile error' do
          expect {
            extract
          }.to raise_error(QUALIBATCertificationsBatimentExtractor::InvalidFile)
        end
      end

      context 'with attestation which does not look like a QUALIBAT certification' do
        let(:filename) { 'strange_attestation' }

        it 'raises an InvalidFile error' do
          expect {
            extract
          }.to raise_error(QUALIBATCertificationsBatimentExtractor::InvalidFile)
        end
      end
    end
  end
end
