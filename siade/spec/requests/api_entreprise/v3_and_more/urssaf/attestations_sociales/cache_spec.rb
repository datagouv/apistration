RSpec.describe 'API Entreprise: URSSAF: attestation de vigilance cache' do
  let(:siren) { valid_siren(:acoss) }

  before do
    host! 'entreprise.api.localtest.me'

    allow(ACOSS::AttestationsSociales::Authenticate).to receive(:call!) { |context| context.token = 'token' }
  end

  [3, 4].each do |version|
    it "serves the v#{version} attestation as soon as the URSSAF recovers from a document that is not a PDF" do
      stub_request(:post, "#{Siade.credentials[:acoss_domain]}/attn/entreprise/v1/demandes/api_entreprise").to_return(
        { status: 200, body: Base64.strict_encode64('<html><body>Service indisponible</body></html>') },
        { status: 200, body: Base64.strict_encode64(attestation_pdf) }
      )

      request_attestation(version)
      expect(response).to have_http_status(:bad_gateway)

      request_attestation(version)
      expect(response).to have_http_status(:ok)
    end
  end

  def request_attestation(version)
    get "/v#{version}/urssaf/unites_legales/#{siren}/attestation_vigilance",
      params: { recipient: valid_siret(:recipient), context: 'context', object: 'object' },
      headers: { 'Authorization' => "Bearer #{yes_jwt}" }
  end

  def attestation_pdf
    Rails.root.join('spec/fixtures/pdfs/urssaf_attestations_sociales/basic.pdf').binread
  end
end
