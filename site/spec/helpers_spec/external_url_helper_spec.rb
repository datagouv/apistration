require 'rails_helper'

RSpec.describe ExternalUrlHelper, type: :helper do
  describe 'external URLs to DataPass' do
    let(:token) { create(:token, authorization_request:) }
    let(:authorization_request) { create(:authorization_request) }
    let(:external_id) { authorization_request.external_id }

    describe '#datapass_authorization_request_url' do
      it 'links the request page of DataPass v2, whose id the webhooks send as external id' do
        expect(datapass_authorization_request_url(authorization_request)).to eq("https://sandbox.datapass.api.gouv.fr/demandes/#{external_id}")
      end
    end
  end
end
