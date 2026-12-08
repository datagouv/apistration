require 'rails_helper'

RSpec.describe 'Endpoint status frame' do
  {
    'API Entreprise' => ['entreprise.api.localtest.me', 'banque_de_france/bilans', 'https://entreprise.api.gouv.fr/ping/banque_de_france/bilans'],
    'API Particulier' => ['particulier.api.localtest.me', 'cnav/aeeh', 'https://particulier.api.gouv.fr/api/cnav_allocation_enfant_handicape/ping']
  }.each do |site, (host, uid, ping_url)|
    context "with #{site}" do
      let(:path) { "/catalogue/#{uid}/status" }

      before do
        host! host
        stub_request(:get, ping_url).to_return(status: 200, body: { status: 'ok' }.to_json)
      end

      it 'answers the frame of the endpoint sheet with its own id' do
        get path, headers: { 'Turbo-Frame' => 'details_desktop_status' }

        expect(response.body).to include('<turbo-frame id="details_desktop_status">')
      end

      it 'answers a scanner sending non UTF-8 bytes in the Turbo-Frame header with the default frame' do
        get path, headers: { 'Turbo-Frame' => "\xC3\xA9\xFF".b }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('<turbo-frame id="endpoint_status">')
      end

      it 'does not reflect a frame id the pages never ask for' do
        get path, headers: { 'Turbo-Frame' => 'injected' }

        expect(response.body).to include('<turbo-frame id="endpoint_status">')
      end
    end
  end
end
