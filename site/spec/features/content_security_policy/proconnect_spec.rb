require 'rails_helper'

RSpec.describe 'Signing in and out with ProConnect under the content security policy', :js, app: :api_entreprise do
  let(:proconnect_origin) { 'https://auth.proconnect.test' }
  let(:reached_urls) { [] }

  before do
    allow(ProConnectConfig).to receive(:domain).and_return("#{proconnect_origin}/api/v2")

    stub_request(:get, %r{/.well-known/openid-configuration}).and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: {
        authorization_endpoint: "#{proconnect_origin}/api/v2/authorize",
        end_session_endpoint: "#{proconnect_origin}/api/v2/session/end"
      }.to_json
    )

    browser = page.driver.browser
    browser.network.intercept
    browser.on(:request) do |request|
      if request.url.start_with?(proconnect_origin)
        reached_urls << request.url
        request.respond(body: '<html><body>Page ProConnect</body></html>', responseHeaders: { 'Content-Type' => 'text/html' })
      else
        request.continue
      end
    end
  end

  it 'lets the login form reach the ProConnect host the site is configured with' do
    visit login_path
    click_button 'login_pro_connect'

    expect(page).to have_text('Page ProConnect')
    expect(reached_urls).to include(start_with("#{proconnect_origin}/api/v2/authorize?"))
  end

  it 'lets the logout link reach the ProConnect host to close the session there too' do
    login_as(create(:user))
    visit authorization_requests_path
    click_link 'logout_button'

    expect(page).to have_text('Page ProConnect')
    expect(reached_urls).to include(start_with("#{proconnect_origin}/api/v2/session/end?"))
  end
end
