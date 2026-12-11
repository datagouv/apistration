RSpec.describe MI::SIAF::Associations::MakeRequest, type: :make_request do
  describe '.call' do
    subject { described_class.call(params:) }

    let(:params) do
      {
        siren_or_siret_or_rna:
      }
    end

    let(:siren_or_siret_or_rna) { siaf_association_rna_id }

    it_behaves_like 'a make request with working mocking_params'

    context 'with an RNA id given in lowercase' do
      let(:siren_or_siret_or_rna) { siaf_association_rna_id.downcase }
      let!(:stubbed_request) { stub_siaf_association(path: siaf_association_rna_id) }

      it 'requests the association by its uppercased RNA id' do
        subject

        expect(stubbed_request).to have_been_requested
      end
    end

    context 'with a siret' do
      let(:siren_or_siret_or_rna) { siaf_association_siret }
      let!(:stubbed_request) { stub_siaf_association(path: "by_siret/#{siaf_association_siret}") }

      it 'requests the association by siret' do
        subject

        expect(stubbed_request).to have_been_requested
      end
    end

    context 'with a siren' do
      let(:siren_or_siret_or_rna) { siaf_association_siren }
      let!(:stubbed_request) { stub_siaf_association(path: "by_siren/#{siaf_association_siren}") }

      it 'requests the association by siren' do
        subject

        expect(stubbed_request).to have_been_requested
      end
    end
  end
end
