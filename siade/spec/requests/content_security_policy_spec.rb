RSpec.describe 'Content security policy' do
  before do
    host! 'entreprise.api.localtest.me'
  end

  it 'forbids any content and any framing on API responses' do
    get '/v2/ping'

    expect(response.headers['Content-Security-Policy']).to eq("default-src 'none'; frame-ancestors 'none'")
  end
end
