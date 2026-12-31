require 'rails_helper'

RSpec.describe 'Content security policy headers' do
  let(:workers_credentials) do
    ActionController::HttpAuthentication::Basic.encode_credentials(
      AdminApientreprise.credentials[:workers_ui_username],
      AdminApientreprise.credentials[:workers_ui_password]
    )
  end

  before { host! 'entreprise.api.localtest.me' }

  it 'enforces the policy outside production, with no inline script allowed and reports sent to the site' do
    get '/'

    policy = response.headers['Content-Security-Policy']

    expect(response.headers).not_to have_key('Content-Security-Policy-Report-Only')
    expect(policy).to include("script-src 'self' https://stats.data.gouv.fr;")
    expect(policy).not_to match(/script-src[^;]*unsafe-inline/)
    expect(policy).to include("form-action 'self' #{ProConnectConfig.origin};")
    expect(policy).to include('report-uri /csp_reports')
  end

  it 'lets Redoc start its search worker on the OpenAPI pages only' do
    get '/developpeurs/openapi'

    expect(response.headers['Content-Security-Policy']).to include("worker-src 'self' blob:;")

    get '/'

    expect(response.headers['Content-Security-Policy']).to include("worker-src 'self';")
  end

  it 'sends the policy on the error pages of the site too' do
    detailed_exceptions = Rails.application.env_config['action_dispatch.show_detailed_exceptions']
    Rails.application.env_config['action_dispatch.show_exceptions'] = :all
    Rails.application.env_config['action_dispatch.show_detailed_exceptions'] = false
    get '/page-inexistante'

    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include('Routing Error')
    expect(response.headers['Content-Security-Policy']).to include("script-src 'self'")
  ensure
    Rails.application.env_config['action_dispatch.show_exceptions'] = :none
    Rails.application.env_config['action_dispatch.show_detailed_exceptions'] = detailed_exceptions
  end

  context 'when the site only reports violations, as in production' do
    around do |example|
      env_config = Rails.application.env_config
      previous = env_config['action_dispatch.content_security_policy_report_only']
      env_config['action_dispatch.content_security_policy_report_only'] = true
      example.run
    ensure
      env_config['action_dispatch.content_security_policy_report_only'] = previous
    end

    it 'sends the policy in report-only mode on the site' do
      get '/'

      expect(response.headers).to have_key('Content-Security-Policy-Report-Only')
      expect(response.headers).not_to have_key('Content-Security-Policy')
    end

    it 'keeps enforcing the policy of the GoodJob dashboard' do
      get '/workers', headers: { 'Authorization' => workers_credentials }
      follow_redirect!(headers: { 'Authorization' => workers_credentials }) while response.redirect?

      expect(response).to have_http_status(:ok)
      expect(response.headers).not_to have_key('Content-Security-Policy-Report-Only')
      expect(response.headers['Content-Security-Policy']).to include("frame-ancestors 'none'", "base-uri 'none'", "form-action 'self';")
      expect(response.headers['Content-Security-Policy']).not_to include('stats.data.gouv.fr')
    end
  end
end
