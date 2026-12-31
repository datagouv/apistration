require 'rails_helper'

RSpec.describe 'Session after signing out' do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:session_cookie_name) { Rails.application.config.session_options.fetch(:key) }

  before do
    host! 'entreprise.api.localtest.me'
    allow(Rails.env).to receive(:to_s).and_return('staging')
    sign_in
  end

  after { travel_back }

  def sign_in
    get '/compte/dev-login', params: { email: user.email }
  end

  def sign_out
    get '/compte/deconnexion'
  end

  def restore_session(cookie)
    cookies[session_cookie_name] = cookie
  end

  def expect_signed_in
    get '/compte'
    expect(response).to have_http_status(:ok)
  end

  def expect_signed_out
    get '/compte'
    expect(response).to redirect_to(login_url)
  end

  it 'is no longer accepted' do
    cookie = cookies[session_cookie_name]
    expect_signed_in
    restore_session(cookie)
    expect_signed_in

    sign_out
    restore_session(cookie)

    expect_signed_out
  end

  it 'stays closed until it would have expired by itself' do
    cookie = cookies[session_cookie_name]
    sign_out
    travel 11.hours
    restore_session(cookie)

    expect_signed_out
  end

  it 'attributes no request to the user anymore' do
    cookie = cookies[session_cookie_name]
    sign_out
    restore_session(cookie)
    logstash_output = StringIO.new
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
    get '/compte'

    expect(JSON.parse(logstash_output.string.lines.last)).to include('path' => '/compte', 'user' => { 'email' => nil, 'role' => 'anonymous' })
  end

  it 'leaves the other sessions of the user open' do
    cookie = cookies[session_cookie_name]
    cookies.delete(session_cookie_name)
    sign_in
    sign_out
    restore_session(cookie)

    expect_signed_in
  end

  it 'is closed too when a new sign in replaced it' do
    cookie = cookies[session_cookie_name]
    sign_in
    expect_signed_in
    restore_session(cookie)

    expect_signed_out
  end

  it 'lets the user sign in again from the same browser' do
    sign_out
    sign_in

    expect_signed_in
  end

  context 'when the cache is unreachable' do
    before do
      unreachable_redis = ActiveSupport::Cache::RedisCacheStore.new(url: 'redis://127.0.0.1:1/0', reconnect_attempts: 0)
      allow(Rails).to receive(:cache).and_return(unreachable_redis)
    end

    it 'keeps users signed in' do
      expect_signed_in
    end

    it 'still signs the browser out, and alerts us' do
      allow(MonitoringService.instance).to receive(:track)
      sign_out

      expect_signed_out
      expect(MonitoringService.instance).to have_received(:track).with('Sign out not recorded in the cache', level: 'error')
    end
  end
end
