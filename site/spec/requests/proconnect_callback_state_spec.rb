require 'rails_helper'

RSpec.describe 'State of the ProConnect callback' do
  let(:user) { create(:user) }
  let(:state) { Rack::Utils.parse_query(URI(response.location).query)['state'] }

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
    stub_request(:post, 'https://proconnect.test/token').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: { access_token: 'access-token', id_token: JSON::JWT.new(acr: 'eidas1-mfa').to_s }.to_json
    )
    identify_as(user)
  end

  def identify_as(account)
    stub_request(:get, 'https://proconnect.test/userinfo').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/jwt' },
      body: JSON::JWT.new(sub: account.oauth_api_gouv_id, email: account.email, given_name: account.first_name, usual_name: account.last_name).to_s
    )
  end

  def return_from_proconnect(**params)
    get '/auth/proconnect_api_entreprise/callback', params: { code: 'authorization-code', **params }
  end

  def sign_in
    post '/auth/proconnect_api_entreprise'
    state.tap { |state| return_from_proconnect(state:) }
  end

  def signed_in_account
    get '/compte'
    Nokogiri::HTML(response.body).at_css('#user_details')&.text
  end

  def expect_refusal
    expect(response).to redirect_to(%r{/auth/failure})
    expect(WebMock).not_to have_requested(:post, 'https://proconnect.test/token')
  end

  it 'signs the user in when the state is the one of the request' do
    sign_in

    expect(signed_in_account).to include(user.email)
  end

  context 'when nobody is signed in' do
    [{}, { state: '' }, { state: 'unknown' }].each do |params|
      it "refuses a callback with #{params.presence || 'no state'} when no sign in was requested" do
        return_from_proconnect(**params)

        expect_refusal
        expect(signed_in_account).to be_nil
      end

      it "refuses a callback with #{params.presence || 'no state'} while a sign in is pending" do
        post '/auth/proconnect_api_entreprise'
        return_from_proconnect(**params)

        expect_refusal
        expect(signed_in_account).to be_nil
      end
    end

    it 'still accepts the pending sign in after a refused callback' do
      post '/auth/proconnect_api_entreprise'
      pending_state = state
      return_from_proconnect(state: 'unknown')
      return_from_proconnect(state: pending_state)

      expect(signed_in_account).to include(user.email)
    end

    it 'refuses an error from ProConnect that has no state' do
      allow(MonitoringService.instance).to receive(:track)
      get '/auth/proconnect_api_entreprise/callback', params: { error: 'access_denied' }

      expect(response).to redirect_to(%r{/auth/failure})
      expect(MonitoringService.instance).not_to have_received(:track)
    end
  end

  context 'when a user is signed in' do
    let(:other_user) { create(:user) }

    it 'keeps the account when the callback has no state' do
      sign_in
      WebMock.reset_executed_requests!
      identify_as(other_user)
      return_from_proconnect

      expect_refusal
      expect(signed_in_account).to include(user.email)
    end

    it 'keeps the account when the state was already used' do
      used_state = sign_in
      WebMock.reset_executed_requests!
      identify_as(other_user)
      return_from_proconnect(state: used_state)

      expect_refusal
      expect(signed_in_account).to include(user.email)
    end
  end

  it 'refuses a state already used by a sign in that did not succeed' do
    stub_request(:post, 'https://proconnect.test/token').and_return(
      status: 200,
      headers: { 'Content-Type' => 'application/json' },
      body: { access_token: 'access-token', id_token: JSON::JWT.new(acr: 'eidas1').to_s }.to_json
    )
    used_state = sign_in
    WebMock.reset_executed_requests!
    return_from_proconnect(state: used_state)

    expect_refusal
  end
end
