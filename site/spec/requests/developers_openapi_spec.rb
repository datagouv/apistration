require 'rails_helper'

RSpec.describe 'GET /developpeurs/openapi' do
  def page_title
    Nokogiri::HTML(response.body).at('title').text
  end

  it 'names the page in the API Entreprise tab title' do
    host! 'entreprise.api.localtest.me'

    get '/developpeurs/openapi'

    expect(page_title).to eq('Documentation OpenAPI (Swagger) — API Entreprise')
  end

  it 'names the page in the API Particulier tab title' do
    host! 'particulier.api.localtest.me'

    get '/developpeurs/openapi'

    expect(page_title).to eq('Documentation OpenAPI (Swagger) — API Particulier')
  end

  it 'downloads the OpenAPI file under its own name, not « true.txt »' do
    host! 'entreprise.api.localtest.me'

    get '/developpeurs/openapi'

    link = Nokogiri::HTML(response.body).at('a[download]')
    expect(link['href']).to eq('/open-api-without-deprecated-paths.yml')
    expect(link['download']).to be_empty
  end
end
