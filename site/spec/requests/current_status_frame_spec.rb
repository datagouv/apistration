require 'rails_helper'

RSpec.describe 'Current status frame' do
  before do
    allow_any_instance_of(StatusPage).to receive(:current_status).and_return(:up) # rubocop:todo RSpec/AnyInstance
  end

  {
    'API Entreprise' => ['entreprise.api.localtest.me', '/apis/status'],
    'API Particulier' => ['particulier.api.localtest.me', '/status/apis']
  }.each do |site, (host, path)|
    context "with #{site}" do
      before { host! host }

      it 'answers the header frame with its own id' do
        get path, headers: { 'Turbo-Frame' => 'current_status' }

        expect(response.body).to include('<turbo-frame id="current_status">')
      end

      it 'answers the copy of the header frame DSFR puts in the mobile menu with the id of this copy' do
        get path, headers: { 'Turbo-Frame' => 'current_status-mobile' }

        expect(response.body).to include('<turbo-frame id="current_status-mobile">')
      end

      it 'answers the home page card with the status alone, the card already linking to the status page' do
        get path, headers: { 'Turbo-Frame' => 'current_status-card' }

        expect(response.body).to include('<turbo-frame id="current_status-card">')
        expect(response.body).to include('circle-success')
        expect(response.body).not_to include('<a ')
      end

      it 'answers a scanner sending non UTF-8 bytes in the Turbo-Frame header with the default frame' do
        get path, headers: { 'Turbo-Frame' => "\xC3\xA9\xFF".b }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('<turbo-frame id="current_status">')
      end

      it 'does not reflect a frame id the header never asks for' do
        get path, headers: { 'Turbo-Frame' => 'injected' }

        expect(response.body).to include('<turbo-frame id="current_status">')
      end

      it 'keeps the default frame id when the page is opened directly' do
        get path

        expect(response.body).to include('<turbo-frame id="current_status">')
      end
    end
  end
end
