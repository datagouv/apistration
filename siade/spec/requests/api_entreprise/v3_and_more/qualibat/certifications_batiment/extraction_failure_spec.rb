RSpec.describe 'API Entreprise: Qualibat: certification bâtiment whose PDF cannot be read' do
  let(:siret) { valid_siret(:qualibat) }

  before do
    host! 'entreprise.api.localtest.me'

    allow(QUALIBAT::CertificationsBatiment::Authenticate).to receive(:call!) { |context| context.token = 'token' }
  end

  {
    'is invalid' => ['unbalanced_graphics_state.pdf', 'invalid_file'],
    'has an unsupported format' => ['amiante.pdf', 'amiante_pdf_not_supported']
  }.each do |reason, (pdf, extractor_error)|
    it "gives both insurances the documented keys nom and identifiant, empty, when the PDF #{reason}" do
      stub_request(:get, "#{Siade.credentials[:qualibat_api_url]}/certificat/#{siret}").to_return(
        status: 200,
        body: Rails.root.join('spec/fixtures/pdfs/qualibat_certifications_batiment', pdf).binread
      )

      get "/v4/qualibat/etablissements/#{siret}/certification_batiment",
        params: { recipient: valid_siret(:recipient), context: 'context', object: 'object' },
        headers: { 'Authorization' => "Bearer #{yes_jwt}" }

      expect(response).to have_http_status(:ok)
      expect(response_json.dig(:meta, :extractor_error)).to eq(extractor_error)
      expect(response_json.dig(:data, :entity)).to eq(
        assurance_responsabilite_travaux: { nom: nil, identifiant: nil },
        assurance_responsabilite_civile: { nom: nil, identifiant: nil },
        certifications: []
      )
    end
  end
end
