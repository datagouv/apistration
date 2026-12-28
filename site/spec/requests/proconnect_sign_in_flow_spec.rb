require 'rails_helper'

RSpec.describe 'ProConnect sign-in through the real OmniAuth strategy' do
  let(:proconnect_url) { 'https://fca.integ01.dev-agentconnect.fr/api/v2' }
  let(:jwt_key) { 'proconnect-test-key' }
  let(:userinfo_claims) do
    {
      sub: 'proconnect-sub-1',
      email: 'agent@example.gouv.fr',
      given_name: 'Camille',
      usual_name: 'Martin',
      idp_id: 'idp-abc',
      siret: '13002526500013'
    }
  end
  let(:id_token_claims) { { sub: 'proconnect-sub-1', acr: 'eidas1-mfa' } }

  def signed(claims)
    JSON::JWT.new(claims).sign(jwt_key, :HS256).to_s
  end

  before do
    host! 'entreprise.api.localtest.me'

    stub_request(:get, %r{/.well-known/openid-configuration})
      .to_return(
        headers: { 'Content-Type' => 'application/json' },
        body: {
          authorization_endpoint: "#{proconnect_url}/authorize",
          token_endpoint: "#{proconnect_url}/token",
          userinfo_endpoint: "#{proconnect_url}/userinfo",
          end_session_endpoint: "#{proconnect_url}/session/end"
        }.to_json
      )

    stub_request(:post, "#{proconnect_url}/token")
      .to_return(
        headers: { 'Content-Type' => 'application/json' },
        body: { access_token: 'access', id_token: signed(id_token_claims), refresh_token: 'refresh' }.to_json
      )

    stub_request(:get, "#{proconnect_url}/userinfo")
      .with(headers: { 'Authorization' => 'Bearer access' })
      .to_return(headers: { 'Content-Type' => 'application/jwt' }, body: signed(userinfo_claims))
  end

  def sign_in_through_proconnect
    post '/auth/proconnect_api_entreprise'
    state = Rack::Utils.parse_query(URI(response.location).query).fetch('state')

    get '/auth/proconnect_api_entreprise/callback', params: { code: 'authorization-code', state: }
  end

  it 'creates the user from the ProConnect identity and signs them in' do
    expect { sign_in_through_proconnect }.to change(User, :count).by(1)

    user = User.last

    expect(user).to have_attributes(
      email: 'agent@example.gouv.fr',
      first_name: 'Camille',
      last_name: 'Martin',
      oauth_api_gouv_id: 'proconnect-sub-1'
    )
    expect(response).to redirect_to(%r{/compte/demandes})
  end

  context 'when ProConnect did not enforce MFA' do
    let(:id_token_claims) { { sub: 'proconnect-sub-1', acr: 'eidas1' } }

    it 'refuses the sign-in' do
      expect { sign_in_through_proconnect }.not_to change(User, :count)
    end
  end
end
