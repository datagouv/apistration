RSpec.describe 'API Entreprise: Qualibat: certification bâtiment cache' do
  let(:siret) { valid_siret(:qualibat) }

  before do
    host! 'entreprise.api.localtest.me'

    allow(QUALIBAT::CertificationsBatiment::Authenticate).to receive(:call!) { |context| context.token = 'token' }
  end

  [3, 4].each do |version|
    it "serves the v#{version} certificate as soon as Qualibat recovers from a page that is not a PDF" do
      stub_request(:get, "#{Siade.credentials[:qualibat_api_url]}/certificat/#{siret}").to_return(
        { status: 200, body: '<html><body>Service indisponible</body></html>' },
        { status: 200, body: certificate_pdf }
      )

      request_certificate(version)
      expect(response).to have_http_status(:bad_gateway)

      request_certificate(version)
      expect(response).to have_http_status(:ok)
    end
  end

  def request_certificate(version)
    get "/v#{version}/qualibat/etablissements/#{siret}/certification_batiment",
      params: { recipient: valid_siret(:recipient), context: 'context', object: 'object' },
      headers: { 'Authorization' => "Bearer #{yes_jwt}" }
  end

  def certificate_pdf
    Rails.root.join('spec/fixtures/pdfs/qualibat_certifications_batiment/one_page.pdf').binread
  end
end
