require 'rails_helper'

RSpec.describe EndpointHelper, type: :helper do
  describe '#endpoint_table_of_contents' do
    def anchors(endpoint, **)
      helper.endpoint_table_of_contents(endpoint, **).keys
    end

    context 'with an API Entreprise sheet that has every section' do
      let(:endpoint) { APIEntreprise::Endpoint.find('insee/unites_legales') }

      it 'lists its sections in the order of the sheet' do
        expect(anchors(endpoint)).to eq(%w[perimetre donnees erreurs faq historique cgu])
      end

      it 'labels each section' do
        expect(helper.endpoint_table_of_contents(endpoint)).to include('faq' => 'Q & R', 'cgu' => "Conditions d'utilisation")
      end

      it 'leaves out the questions when the sheet has none' do
        endpoint.faq = []

        expect(anchors(endpoint)).not_to include('faq')
      end
    end

    context 'with an API Entreprise sheet not implemented yet' do
      let(:endpoint) { APIEntreprise::Endpoint.find('agence_bio/certifications_bio') }

      it 'lists only the perimeter, the only section such a sheet shows' do
        expect(anchors(endpoint)).to eq(%w[perimetre])
      end
    end

    context 'with an API Particulier sheet' do
      let(:endpoint) { APIParticulier::Endpoint.find('cnav/quotient_familial') }

      it 'lists the call modalities and the scopes, which only this sheet shows' do
        expect(anchors(endpoint, with_parameters_details: true, with_scopes: true)).to eq(%w[perimetre parameters_details donnees scopes erreurs faq historique cgu])
      end
    end
  end

  describe '#endpoint_card_title_tag' do
    it 'ranks a catalogue card right under the page title' do
      allow(helper).to receive(:controller_name).and_return('endpoints')

      expect(helper.endpoint_card_title_tag).to eq(:h2)
    end

    it 'ranks a home page card under the title of its section' do
      allow(helper).to receive(:controller_name).and_return('pages')

      expect(helper.endpoint_card_title_tag).to eq(:h3)
    end
  end
end
