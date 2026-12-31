require 'rails_helper'

RSpec.describe 'POST /csp_reports' do
  include ActiveJob::TestHelper

  let(:secret) { 'tok3n-SECRET-value' }
  let(:log_output) { StringIO.new }

  def post_report(report, content_type: 'application/csp-report')
    post '/csp_reports', params: { 'csp-report' => report }.to_json, headers: { 'Content-Type' => content_type }
  end

  def forwarded_reports
    enqueued_jobs.select { |job| job['job_class'] == 'ForwardCspReportJob' }.map { |job| ActiveJob::Arguments.deserialize(job['arguments']).first }
  end

  before do
    host! 'entreprise.api.localtest.me'
    Rails.application.config.rate_limit_store.clear
    Rails.logger.broadcast_to(ActiveSupport::Logger.new(log_output))
  end

  after { Rails.logger.broadcasts.pop }

  {
    'a token shared by magic link' => ['entreprise.api.localtest.me', '/public/jetons/%s', '/public/jetons/:access_token'],
    'an attestation checked by its token' => ['particulier.api.localtest.me', '/attestations/verification/%s', '/attestations/verification/:token'],
    'a changelog unsubscription link' => ['entreprise.api.localtest.me', '/nouveautes/desinscription/%s', '/nouveautes/desinscription/:token']
  }.each do |page, (page_host, path, pattern)|
    describe "a violation on #{page}" do
      let(:document_uri) { "http://#{page_host}#{format(path, secret)}?access_token=#{secret}" }

      let(:report) do
        {
          'document-uri' => document_uri,
          'referrer' => "http://#{page_host}/compte?token=#{secret}",
          'violated-directive' => 'form-action',
          'effective-directive' => 'form-action',
          'original-policy' => "default-src 'self'",
          'blocked-uri' => "https://elsewhere.example/authorize?state=#{secret}",
          'source-file' => document_uri,
          'script-sample' => "location='/x?#{secret}'",
          'line-number' => 12,
          'column-number' => 4,
          'disposition' => 'report',
          'status-code' => 200
        }
      end

      it 'forwards the route pattern instead of the URL, without the referrer, the token nor the blocked query' do
        post_report(report)

        expect(response).to have_http_status(:no_content)
        expect(forwarded_reports).to contain_exactly(
          'document-uri' => "http://#{page_host}#{pattern}",
          'effective-directive' => 'form-action',
          'violated-directive' => 'form-action',
          'blocked-uri' => 'https://elsewhere.example',
          'source-file' => pattern,
          'line-number' => 12,
          'column-number' => 4,
          'disposition' => 'report'
        )
      end

      it 'keeps the token out of the job arguments, the forwarded report and the logs' do
        sentry = stub_request(:post, 'https://sentry.test/api/1/security/')
          .with(query: { 'sentry_key' => 'public', 'sentry_environment' => 'staging' }).to_return(status: 200)

        post_report(report)
        allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new('staging'))
        allow(AdminApientreprise).to receive(:credentials).and_wrap_original { |original| original.call.merge(sentry_dsn: 'https://public@sentry.test/1') }
        perform_enqueued_jobs

        expect(sentry).to have_been_requested
        expect(WebMock::RequestRegistry.instance.requested_signatures.hash.keys.map(&:body).join).not_to include(secret)
        expect(log_output.string).not_to include(secret)
      end
    end
  end

  it 'retries, then fails, a report Sentry refuses, so the refusal shows in the job errors' do
    stub_request(:post, %r{\Ahttps://sentry.test/api/1/security/}).to_return(status: 429)
    allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new('staging'))
    allow(AdminApientreprise).to receive(:credentials).and_wrap_original { |original| original.call.merge(sentry_dsn: 'https://public@sentry.test/1') }

    expect { ForwardCspReportJob.perform_now({ 'document-uri' => 'http://entreprise.api.localtest.me/' }) }
      .to have_enqueued_job(ForwardCspReportJob)
  end

  it 'keeps the path of a script served by the site, without its query' do
    post_report(
      {
        'document-uri' => 'http://entreprise.api.localtest.me/',
        'effective-directive' => 'script-src-elem',
        'blocked-uri' => 'https://cdn.example/lib.js?v=1',
        'source-file' => 'http://entreprise.api.localtest.me/assets/api_entreprise-abc.js?x=1'
      }
    )

    expect(forwarded_reports.sole).to include('blocked-uri' => 'https://cdn.example', 'source-file' => '/assets/api_entreprise-abc.js')
  end

  it 'keeps the keyword of an inline or eval violation' do
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'script-src-elem', 'blocked-uri' => 'inline' })

    expect(forwarded_reports.sole).to include('blocked-uri' => 'inline')
  end

  it 'drops the known violation of the Redoc logo and those of browser extensions' do
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/developpeurs/openapi', 'effective-directive' => 'img-src', 'blocked-uri' => 'https://cdn.redoc.ly/redoc/logo-mini.svg' })
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'script-src', 'blocked-uri' => 'inline', 'source-file' => 'chrome-extension://abcdef/content.js' })

    expect(forwarded_reports).to be_empty
  end

  it 'keeps no token from values a browser would never send but a crafted report could' do
    post_report(
      {
        'document-uri' => 'http://entreprise.api.localtest.me/',
        'effective-directive' => 'script-src-elem',
        'blocked-uri' => "mailto:#{secret}",
        'source-file' => "http://ENTREPRISE.api.localtest.me/assets/../public/jetons/#{secret}",
        'disposition' => secret
      }
    )
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => secret, 'violated-directive' => 'img-src', 'blocked-uri' => "/public/jetons/#{secret}" })
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'img-src', 'source-file' => "https://cdn.example/#{secret}/lib.js" })

    expect(response).to have_http_status(:no_content)
    expect(forwarded_reports.size).to eq(3)
    expect(forwarded_reports.to_s).not_to include(secret)
  end

  it 'answers malformed values without failing' do
    post_report({ 'document-uri' => ['http://entreprise.api.localtest.me/'], 'effective-directive' => 'img-src', 'line-number' => [1], 'column-number' => { 'a' => 1 } })
    post '/csp_reports', params: { 'csp-report' => [%w[a b c]] }.to_json, headers: { 'Content-Type' => 'application/csp-report' }
    post '/csp_reports', params: [1].to_json, headers: { 'Content-Type' => 'application/csp-report' }

    expect(response).to have_http_status(:no_content)
    expect(forwarded_reports).to be_empty
  end

  it 'drops reports naming a browser extension by its bare scheme, in the source or the blocked resource' do
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'script-src', 'blocked-uri' => 'inline', 'source-file' => 'chrome-extension' })
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'script-src-elem', 'blocked-uri' => 'moz-extension://abcdef/inject.js' })

    expect(forwarded_reports).to be_empty
  end

  it 'ignores a body that is not a report' do
    post '/csp_reports', params: 'not json', headers: { 'Content-Type' => 'application/csp-report' }

    expect(response).to have_http_status(:no_content)
    expect(forwarded_reports).to be_empty
  end

  it 'refuses a body over 16 KB' do
    post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'img-src', 'script-sample' => 'a' * 17.kilobytes })

    expect(response).to have_http_status(:content_too_large)
    expect(forwarded_reports).to be_empty
  end

  it 'only answers the report media type, so that no other body is parsed into logged parameters' do
    expect {
      post_report({ 'document-uri' => "http://entreprise.api.localtest.me/public/jetons/#{secret}" }, content_type: 'application/json')
    }.to raise_error(ActionController::RoutingError)

    expect(log_output.string).not_to include(secret)
  end

  it 'limits the reports of one IP to 30 a minute' do
    31.times { post_report({ 'document-uri' => 'http://entreprise.api.localtest.me/', 'effective-directive' => 'img-src', 'blocked-uri' => 'data' }) }

    expect(response).to have_http_status(:too_many_requests)
    expect(forwarded_reports.size).to eq(30)
  end
end
