RSpec.describe DGFIPAttestationFiscaleExtractor, type: :extractor do
  describe '#perform' do
    subject { described_class.new(pdf_content).perform }

    let(:pdf_content) { Rails.root.join(pdf_path).read }

    {
      'has several spaces between its words' => 'Impossible  de délivrer votre attestation de  régularité fiscale',
      'has misread accents' => 'Impossible de dÈlivrer votre attestation de rÈgularitÈ fiscale'
    }.each do |description, refusal|
      context "when the refusal #{description}" do
        let(:pdf_content) { generate_pdf([{ text: refusal }]) }

        it 'does not take the refusal for a valid attestation' do
          expect(subject).to eq({ valid: false, error: :not_delivered })
        end
      end
    end

    context 'with valid files' do
      let(:pdf_path) { "spec/fixtures/pdfs/dgfip_attestations_fiscales/#{kind}.pdf" }

      context 'with basic file' do
        let(:kind) { 'basic' }

        it do
          expect(subject).to eq(
            {
              valid: true
            }
          )
        end
      end

      context 'with not delivered file' do
        let(:kind) { 'not_delivered' }

        it do
          expect(subject).to eq(
            {
              valid: false,
              error: :not_delivered
            }
          )
        end
      end
    end
  end
end
