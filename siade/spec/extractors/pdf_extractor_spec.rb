require 'rails_helper'

RSpec.describe PDFExtractor, type: :extractor do
  before(:all) do
    class DummyPDFExtractor < PDFExtractor
      def extract
        pdf_reader.pages.first.text
      end
    end

    class SlowHexData < String
      def gsub!(*)
        loop { hash }
      end
    end

    class FilterBoundPDFExtractor < PDFExtractor
      def extract
        PDF::Reader::Filter::AsciiHex.new.filter(SlowHexData.new('41'))
      end
    end

    class BuggyPDFExtractor < PDFExtractor
      def extract
        pages.first.text.undefined_extraction_step
      end
    end
  end

  describe '#perform' do
    subject { DummyPDFExtractor.new(pdf_io).perform }

    context 'when the pdf is valid' do
      let(:pdf_io) { Rails.root.join('spec/fixtures/dummy.pdf').read }

      it { is_expected.to eq('Dummy PDF file') }
    end

    context 'when the pdf is invalid' do
      let(:pdf_io) { Rails.root.join('spec/fixtures/dummy.jpg').read }

      it 'raises an error' do
        expect { subject }.to raise_error(PDFExtractor::InvalidFile)
      end
    end

    context 'when the pdf nests form XObjects to make its text exponentially long to read (CVE-2026-159134)' do
      let(:pdf_io) { Rails.root.join('spec/fixtures/pdfs/nested_form_xobjects.pdf').read }

      it 'rejects it as an invalid file without waiting for the maximum duration' do
        expect { Timeout.timeout(5) { subject } }.to raise_error(PDFExtractor::InvalidFile) { |error| expect(error).not_to be_a(PDFExtractor::ExtractionTimeout) }
      end
    end

    context 'when the pdf is too long to read' do
      let(:pdf_io) { Rails.root.join('spec/fixtures/dummy.pdf').read }

      before do
        stub_const('PDFExtractor::MAX_DURATION_IN_SECONDS', 0.5)
        allow(PDF::Reader).to receive(:new) { loop { hash } }
      end

      it 'gives up once the maximum duration is reached' do
        expect { Timeout.timeout(5) { subject } }.to raise_error(PDFExtractor::ExtractionTimeout)
      end

      it 'alerts with the extractor concerned' do
        expect(MonitoringService.instance).to receive(:track_with_added_context).with(
          'error',
          '[PDF] Text extraction timed out',
          { extractor: 'DummyPDFExtractor', max_duration_in_seconds: 0.5 },
          fingerprint: %w[pdf-extraction-timeout DummyPDFExtractor]
        )

        expect { Timeout.timeout(5) { subject } }.to raise_error(PDFExtractor::ExtractionTimeout)
      end
    end

    context 'when the maximum duration is reached inside a pdf-reader filter which rescues every exception' do
      subject { FilterBoundPDFExtractor.new(nil).perform }

      before { stub_const('PDFExtractor::MAX_DURATION_IN_SECONDS', 0.2) }

      it 'still reports a timeout, not a malformed file' do
        expect { Timeout.timeout(5, RuntimeError) { subject } }.to raise_error(PDFExtractor::ExtractionTimeout)
      end
    end

    context 'when the extraction code itself is broken' do
      subject { BuggyPDFExtractor.new(Rails.root.join('spec/fixtures/dummy.pdf').read).perform }

      it 'lets the error surface instead of blaming the file' do
        expect { subject }.to raise_error(NoMethodError, /undefined_extraction_step/)
      end
    end
  end
end
