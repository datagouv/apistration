require 'rails_helper'

RSpec.describe EndpointHelper, type: :helper do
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
