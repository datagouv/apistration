require 'rails_helper'

RSpec.describe 'MI - SIAF : Associations, download of an attachment', api: :entreprise do
  subject(:download) { get URI(link).path }

  let(:authorization_request) { AuthorizationRequest.create!(scopes:) }
  let(:token) { Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 1.day.from_now.to_i) }
  let(:scopes) { %w[associations_mi_siaf associations_mi_siaf_controle] }
  let(:bearer) { TokenFactory.new(scopes).valid(uid: token.id) }

  let(:link) do
    get "/v3/ministere_interieur/siaf/associations/#{siaf_association_rna_id}",
      params: { recipient: valid_siret, context: 'test', object: 'test' },
      headers: { 'Authorization' => "Bearer #{bearer}" }

    response_json[:data][:documents].find { |document| document[:type] == 'Procès verbal' }[:url]
  end

  let!(:siaf_attachment) do
    stub_request(:get, "#{Siade.credentials[:siaf_url]}/api/v1/associations/#{siaf_association_rna_id}/attachment/minutes-file")
      .with(headers: { 'Token' => Siade.credentials[:siaf_token] })
      .to_return(status: 200, body: "%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF")
  end

  before do
    payload = JSON.parse(read_payload_file('mi/siaf/associations/valid.json'))
    payload['files'] = [payload['files'].first.merge('id' => 'minutes-file', 'typeFile' => 'Procès verbal', 'name' => '12.03.2024_PV')]

    stub_siaf_association(body: payload.to_json)
  end

  it 'serves a download url of the file fetched from the SIAF' do
    download

    expect(response).to have_http_status(:ok)
    expect(response_json[:data][:document_url]).to match(%r{\Ahttp://test\.entreprise\.api\.gouv\.fr/proxy/files/[a-f0-9-]{36}\z})
    expect(siaf_attachment).to have_been_requested
  end

  context 'when the token lost the scope of the attachment after getting the link' do
    it 'refuses the download without calling the SIAF' do
      link
      authorization_request.update!(scopes: %w[associations_mi_siaf])

      download

      expect(response).to have_http_status(:forbidden)
      expect(siaf_attachment).not_to have_been_requested
    end
  end
end
