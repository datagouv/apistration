require 'rails_helper'

RSpec.describe 'Admin reauthentication with ProConnect' do
  include ActiveSupport::Testing::TimeHelpers

  after { travel_back }

  let(:admin) { create(:user, :admin) }
  let(:user) { admin }
  let(:acr) { 'eidas1-mfa' }
  let(:requested_page) { '/admin/users?page=2' }
  let(:authorization_params) { Rack::Utils.parse_query(URI(response.location).query) }

  before do
    host! 'entreprise.api.localtest.me'

    stub_request(:get, %r{/.well-known/openid-configuration}).and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: {
        authorization_endpoint: 'https://proconnect.test/authorize',
        token_endpoint: 'https://proconnect.test/token',
        userinfo_endpoint: 'https://proconnect.test/userinfo'
      }.to_json
    )
    stub_request(:get, 'https://proconnect.test/userinfo').and_return do
      {
        status: 200,
        headers: { 'Content-Type' => 'application/jwt' },
        body: JSON::JWT.new(sub: user.oauth_api_gouv_id, email: user.email, given_name: user.first_name, usual_name: user.last_name).to_s
      }
    end
  end

  def return_from_proconnect(authenticated_at:, acr: 'eidas1-mfa', id_token_padding: nil)
    stub_request(:post, 'https://proconnect.test/token').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: { access_token: 'access-token', id_token: JSON::JWT.new({ acr:, auth_time: authenticated_at&.to_i, id_token_padding: }.compact).to_s }.to_json
    )

    get '/auth/proconnect_api_entreprise/callback', params: { code: 'authorization-code', state: Rack::Utils.parse_query(URI(response.location).query)['state'] }
  end

  def sign_in(authenticated_at: Time.current)
    post '/auth/proconnect_api_entreprise'
    return_from_proconnect(authenticated_at:)
  end

  def sign_in_with_real_size_token
    post '/auth/proconnect_api_entreprise'
    return_from_proconnect(authenticated_at: 2.hours.ago, id_token_padding: 'x' * 800)
  end

  def signed_in_account
    get '/compte'
    Nokogiri::HTML(response.body).at_css('#user_details').text
  end

  def show_error_pages
    error_pages = { 'action_dispatch.show_exceptions' => :all, 'action_dispatch.show_detailed_exceptions' => false }
    allow(Rails.application).to receive(:env_config).and_return(Rails.application.env_config.merge(error_pages))
  end

  def confirm_identity
    follow_redirect! while response.redirect?
    post Nokogiri::HTML(response.body).at_css('form:has(#login_pro_connect)')['action'], headers: { 'Referer' => request.url }
  end

  def expect_identity_confirmation
    expect(response).to redirect_to(%r{/admin/verification\?return_to=})
  end

  context 'when the admin has just signed in with ProConnect' do
    before { sign_in }

    it 'opens the admin space without asking to authenticate again' do
      get requested_page

      expect(response).to have_http_status(:ok)
    end

    it 'keeps the admin space open while the admin is active, up to 4 hours' do
      4.times do
        travel 50.minutes
        get requested_page
        expect(response).to have_http_status(:ok)
      end

      travel 41.minutes
      get requested_page

      expect_identity_confirmation
    end

    it 'asks to authenticate again after an hour without any admin page, even if active elsewhere' do
      travel 50.minutes
      get '/compte/demandes'
      travel 11.minutes
      get requested_page

      expect_identity_confirmation
    end
  end

  context 'when ProConnect signed the admin in from an authentication older than an hour' do
    before { sign_in(authenticated_at: 2.hours.ago) }

    it 'sends the admin to ProConnect with a forced authentication and the same acr' do
      get requested_page
      confirm_identity

      expect(response.location.to_s).to start_with('https://proconnect.test/authorize?')
      expect(authorization_params['max_age']).to eq('1')
      expect(JSON.parse(authorization_params['claims'])['id_token']['acr']).to eq('essential' => true, 'values' => %w[eidas1-mfa eidas2 eidas3])
    end

    it 'opens the requested admin page after a fresh authentication' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      expect(response).to redirect_to("http://entreprise.api.localtest.me#{requested_page}")
      follow_redirect!
      expect(response).to have_http_status(:ok)
    end

    it 'refuses the admin space when ProConnect reuses the old authentication' do
      get requested_page
      confirm_identity
      expect { return_from_proconnect(authenticated_at: 10.minutes.ago) }.to emit_security_event('auth.login.attempted').with(
        actor: { email: admin.email, role: 'anonymous' },
        target: { type: 'user', id: nil },
        details: { method: 'proconnect', mfa: true, acr:, reason: 'stale_authentication', outcome: 'denied' }
      )

      follow_redirect!
      expect(request.path).to eq('/admin/verification')
      expect(response.body).to include('pas confirmé une nouvelle authentification', CGI.escape(requested_page))

      get requested_page
      expect_identity_confirmation
    end

    it 'refuses the admin space when ProConnect does not tell when the authentication happened' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: nil)
      expect_identity_confirmation

      get requested_page
      expect_identity_confirmation
    end

    it 'refuses the admin space when the acr is insufficient' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current, acr: 'eidas1')
      expect_identity_confirmation

      get requested_page
      expect_identity_confirmation
    end

    it 'does not perform a submitted action, and returns to the page of the form' do
      other_user = create(:user)

      expect {
        post "/admin/users/#{other_user.id}/impersonate", headers: { 'Referer' => 'http://entreprise.api.localtest.me/admin/users?page=1' }
      }.not_to change(AdminActivity, :count)

      follow_redirect!
      expect(response.body).to include('pas été enregistrée')

      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)
      expect(response).to redirect_to('http://entreprise.api.localtest.me/admin/users?page=1')
    end

    it 'accepts an authentication dated within a minute of the request, the clocks being apart' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: 50.seconds.ago)

      expect(response).to redirect_to("http://entreprise.api.localtest.me#{requested_page}")
    end

    it 'goes straight to the requested page when the identity was confirmed in another tab' do
      get requested_page
      verification_page = response.location
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      get verification_page

      expect(response).to redirect_to("http://entreprise.api.localtest.me#{requested_page}")
    end

    it 'signs in as usual after an abandoned confirmation' do
      get requested_page
      confirm_identity
      get '/compte/deconnexion'
      sign_in(authenticated_at: 2.hours.ago)

      expect(response).to redirect_to(authorization_requests_url)
      expect(signed_in_account).to include(admin.email)
    end

    it 'does not repeat the unsaved warning once the identity is confirmed' do
      post '/admin/api_requests', headers: { 'Referer' => 'http://entreprise.api.localtest.me/admin/editors/new' }
      verification_page = response.location
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      get verification_page
      follow_redirect!

      expect(request.path).to eq('/admin/editors/new')
      expect(response.body).not_to include('pas été enregistrée')
    end

    it 'shows no unsaved warning when nothing was submitted' do
      get requested_page
      follow_redirect!

      expect(response.body).not_to include('pas été enregistrée')
    end

    it 'returns to the page asked in this tab when another tab asked for another one' do
      get requested_page
      first_tab = response.location
      get '/admin/editors'

      get first_tab
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      expect(response).to redirect_to("http://entreprise.api.localtest.me#{requested_page}")
    end

    {
      '/admin/editors/1/delegation_campaigns/2/import' => '/admin/editors/1/delegation_campaigns/2',
      '/admin/providers/insee/incidents' => '/admin/providers/insee/incidents/new'
    }.each do |submission, form|
      it "returns to #{form} when a preview is confirmed too late" do
        post submission, headers: { 'Referer' => "http://entreprise.api.localtest.me#{submission}/preview" }
        confirm_identity
        return_from_proconnect(authenticated_at: Time.current)
        follow_redirect!

        expect(response).to redirect_to("http://entreprise.api.localtest.me#{form}")
      end
    end

    it 'returns to the page without its filters when they are too long for the session' do
      get '/admin/users', params: { q: 'x' * 4_000 }
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      expect(response).to redirect_to(admin_users_url)
    end

    it 'returns to a page with long filters, even after a refusal, when the session holds real size tokens' do
      filtered_page = "/admin/users?q=#{'x' * 900}"
      sign_in_with_real_size_token
      get filtered_page
      confirm_identity
      return_from_proconnect(authenticated_at: 10.minutes.ago, id_token_padding: 'x' * 800)
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current, id_token_padding: 'x' * 800)

      expect(response).to redirect_to("http://entreprise.api.localtest.me#{filtered_page}")
    end

    it 'opens the usual page at an ordinary sign in after an abandoned confirmation' do
      get '/admin/editors'
      confirm_identity
      get '/compte/deconnexion'
      sign_in

      expect(response).to redirect_to(authorization_requests_url)
    end

    ['//evil.example.com', '/\\evil.example.com', 'https://evil.example.com', ['/admin/editors'], { a: '1' }].each do |return_to|
      it "returns to the users list instead of #{return_to}" do
        get '/admin/verification', params: { return_to: }
        confirm_identity
        return_from_proconnect(authenticated_at: Time.current)

        expect(response).to redirect_to(admin_users_url)
      end
    end

    it 'closes the admin space after an hour even if ProConnect dates the authentication in the future' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: 1.year.from_now)
      travel 61.minutes

      get requested_page
      expect_identity_confirmation
    end

    it 'comes back to the verification page when ProConnect refuses, then to the requested page' do
      get requested_page
      confirm_identity
      get '/auth/proconnect_api_entreprise/callback', params: { error: 'access_denied', state: Rack::Utils.parse_query(URI(response.location).query)['state'] }
      follow_redirect! while response.redirect?

      expect(request.path).to eq('/admin/verification')
      expect(response.body).to include('La connexion avec ProConnect n')

      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)
      expect(response).to redirect_to("http://entreprise.api.localtest.me#{requested_page}")
    end

    it 'returns to the whole page when a section of it asked to authenticate again' do
      get '/admin/providers/insee/global_section', headers: { 'Turbo-Frame' => 'dashboard_global', 'Referer' => 'http://entreprise.api.localtest.me/admin/providers/insee' }
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)

      expect(response).to redirect_to('http://entreprise.api.localtest.me/admin/providers/insee')
    end
  end

  context 'when the admin impersonates a user' do
    let(:impersonated_user) { create(:user) }

    before do
      sign_in
      post "/admin/users/#{impersonated_user.id}/impersonate"
      travel 61.minutes
    end

    it 'asks the admin to authenticate again, then keeps the impersonation' do
      get requested_page
      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)
      follow_redirect!
      expect(response).to have_http_status(:ok)

      get '/compte/demandes'
      expect(response.body).to include("êtes connecté en tant que #{impersonated_user.email}")
    end

    it 'ends the impersonation without authenticating again' do
      expect { post '/admin/users/stop_impersonating' }.to change { AdminActivity.where(name: 'impersonation_stopped').count }.by(1)
      expect(signed_in_account).to include(admin.email)
    end

    it 'drops the impersonation when another account authenticates' do
      get requested_page
      confirm_identity
      other_admin = create(:user, :admin)
      stub_request(:get, 'https://proconnect.test/userinfo').and_return(
        status: 200,
        headers: { 'Content-Type' => 'application/jwt' },
        body: JSON::JWT.new(sub: other_admin.oauth_api_gouv_id, email: other_admin.email, given_name: 'A', usual_name: 'B').to_s
      )
      return_from_proconnect(authenticated_at: Time.current)

      expect(signed_in_account).to include(other_admin.email)
      expect(response.body).not_to include('connecté en tant que')
    end
  end

  context 'when the admin impersonates an editor outside the admin space' do
    let(:impersonated_user) { create(:user, editor: create(:editor, :editor_tokens_ready)) }
    let(:tokens_page) { 'http://entreprise.api.localtest.me/editeur/tokens' }

    before do
      sign_in
      post "/admin/users/#{impersonated_user.id}/impersonate"
    end

    it 'acts for the editor without authenticating again while the admin is active on those pages, up to 4 hours' do
      4.times do
        travel 50.minutes
        expect(signed_in_account).to include(impersonated_user.email)
      end

      travel 39.minutes
      expect { post '/editeur/tokens' }.to change(EditorToken, :count).by(1)

      travel 2.minutes
      expect { post '/editeur/tokens' }.not_to change(EditorToken, :count)
      expect_identity_confirmation
    end

    it 'keeps the admin space open while the admin is active on the pages of the editor' do
      travel 50.minutes
      get '/compte'
      travel 50.minutes
      get requested_page

      expect(response).to have_http_status(:ok)
    end

    it 'does nothing for the editor after an hour of inactivity, and returns to the page of the form' do
      travel 61.minutes

      expect { post '/editeur/tokens', headers: { 'Referer' => tokens_page } }.not_to change(EditorToken, :count)
      expect_identity_confirmation
      follow_redirect!
      expect(response.body).to include('pas été enregistrée')

      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)
      expect(response).to redirect_to(tokens_page)
    end

    it 'shows no page of the editor after an hour of inactivity, then keeps the impersonation once authenticated' do
      travel 61.minutes
      get '/compte'
      expect_identity_confirmation

      confirm_identity
      return_from_proconnect(authenticated_at: Time.current)
      expect(response).to redirect_to('http://entreprise.api.localtest.me/compte')
      expect(signed_in_account).to include(impersonated_user.email)
    end

    it 'ends the impersonation from the verification page, which opens the account of the admin but not the admin space' do
      travel 241.minutes
      get '/compte'
      follow_redirect!
      post Nokogiri::HTML(response.body).at_css('form:has(#stop_impersonate)')['action']
      follow_redirect!
      expect_identity_confirmation

      follow_redirect!
      expect(response.body).not_to include('connecté en tant que')
      expect(signed_in_account).to include(admin.email)
    end

    it 'signs out past the limits without authenticating again' do
      travel 241.minutes
      get '/compte/deconnexion'
      expect(response).to redirect_to(%r{/auth/proconnect_api_entreprise/logout})

      get '/compte'
      expect(response).to redirect_to(login_url)
    end

    it 'does not redirect endlessly a request for a format the verification page does not have' do
      show_error_pages
      travel 61.minutes
      get '/stats', headers: { 'Accept' => 'application/json' }
      expect_identity_confirmation

      get response.location, headers: { 'Accept' => 'application/json' }
      expect(response).not_to be_redirect
    end

    it 'closes the access of the facilitators past the limits without authenticating again' do
      host! 'particulier.api.localtest.me'
      sign_in
      post "/admin/users/#{impersonated_user.id}/impersonate"
      travel 61.minutes

      delete '/facilitateurs'

      expect(response).to redirect_to('http://particulier.api.localtest.me/facilitateurs')
    end

    it 'ends the impersonation as soon as the account is no longer an admin' do
      admin.update!(email: 'former-admin@example.org')
      get '/compte'
      expect(response).to redirect_to(root_url)

      expect(signed_in_account).to include('former-admin@example.org')
    end

    it 'does not resume the impersonation when a former admin signs in again' do
      admin.update!(email: 'former-admin@example.org')
      sign_in

      expect { post '/editeur/tokens' }.not_to change(EditorToken, :count)
      expect(signed_in_account).to include('former-admin@example.org')
    end
  end

  context 'when the admin impersonates nobody' do
    it 'keeps the pages outside the admin space open after 4 hours' do
      sign_in
      travel 241.minutes

      expect(signed_in_account).to include(admin.email)
    end
  end

  context 'when the user is not an admin' do
    let(:user) { create(:user) }

    before { sign_in(authenticated_at: 2.hours.ago) }

    it 'signs in as before, whatever the age of the authentication' do
      expect(response).to redirect_to(authorization_requests_url)
    end

    it 'is sent back to the home page from the admin space, without ProConnect' do
      get requested_page

      expect(response).to redirect_to(root_url)
    end
  end

  context 'when the admin signed in with the development login' do
    before do
      allow(Rails.env).to receive(:to_s).and_return('staging')
      get '/compte/dev-login', params: { email: admin.email }
      travel 5.hours
    end

    it 'never asks to authenticate again' do
      get requested_page

      expect(response).to have_http_status(:ok)
    end

    it 'never asks to authenticate again during an impersonation' do
      impersonated_user = create(:user)
      post "/admin/users/#{impersonated_user.id}/impersonate"
      travel 5.hours

      expect(signed_in_account).to include(impersonated_user.email)
    end

    it 'is not exempt in production' do
      allow(Rails.env).to receive(:to_s).and_return('production')
      get requested_page

      expect_identity_confirmation
    end
  end
end
