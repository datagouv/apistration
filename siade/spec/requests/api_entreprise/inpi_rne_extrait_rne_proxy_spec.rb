require 'rails_helper'

RSpec.describe 'INPI - RNE: Extrait RNE, download link of the document', api: :entreprise do
  include ActiveSupport::Testing::TimeHelpers

  let(:first_caller) { create_token }
  let(:second_caller) { create_token }

  let!(:inpi_request) do
    stub_request(:get, "#{Siade.credentials[:inpi_rne_url]}/api/companies/#{valid_siren}")
      .to_return(status: 200, body: JSON.parse(read_payload_file('inpi/rne/extrait_rne/valid.json')).deep_merge('siren' => valid_siren, 'formality' => { 'siren' => valid_siren }).to_json)
  end

  let!(:pdf_request) do
    stub_request(:get, "https://data.inpi.fr/export/companies?format=pdf&ids=[%22#{valid_siren}%22]")
      .to_return(status: 200, body: "%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF")
  end

  before do
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache.lookup_store(:redis_cache_store, Rails.application.config_for(:cache_redis).merge(namespace: "extrait_rne_link_#{SecureRandom.hex}")))
    allow(INPI::RNE::Authenticate).to receive(:call!) { |context| context.token = 'token' }
  end

  def create_token
    authorization_request = AuthorizationRequest.create!(scopes: Scope.all)

    Token.create!(authorization_request:, iat: 1.day.ago.to_i, exp: 2.days.from_now.to_i)
  end

  def document_url_for(token)
    get "/v3/inpi/rne/unites_legales/#{valid_siren}/extrait_rne",
      params: { recipient: valid_siret, context: 'test', object: 'test' },
      headers: { 'Authorization' => "Bearer #{TokenFactory.new(Scope.all).valid(uid: token.id)}" }

    response_json[:data][:document_url]
  end

  def link_params(url)
    JSON.parse(StringEncryptorService.instance.decrypt_url_safe(URI(url).path.split('/').last))
  end

  it 'gives each caller a link of its own when the extract comes from the cache' do
    links = [first_caller, second_caller].map { |token| document_url_for(token) }

    expect(links.map { |link| link_params(link)['token_id'] }).to eq([first_caller.id, second_caller.id])
    expect(inpi_request).to have_been_requested.once
  end

  it 'gives a link which still downloads the document when the extract was cached more than one hour ago' do
    travel_to(Time.zone.now.change(hour: 12)) { document_url_for(first_caller) }

    travel_to(Time.zone.now.change(hour: 12) + 61.minutes) do
      get URI(document_url_for(first_caller)).path

      expect(response).to have_http_status(:ok)
      expect(response_json[:data][:document_url]).to match(%r{\Ahttp://test\.entreprise\.api\.gouv\.fr/proxy/files/[a-f0-9-]{36}\z})
      expect(inpi_request).to have_been_requested.once
      expect(pdf_request).to have_been_requested.once
    end
  end
end
