class ForwardCspReportJob < ApplicationJob
  SENTRY_ENVIRONMENTS = %w[production staging].freeze

  def perform(report)
    return if sentry_csp_report_uri.nil?

    Faraday.post(sentry_csp_report_uri, { 'csp-report' => report }.to_json, 'Content-Type' => 'application/csp-report').tap do |response|
      raise "Sentry refused a CSP report (#{response.status})" unless response.success?
    end
  end

  private

  def sentry_csp_report_uri
    dsn = Sentry::DSN.new(AdminApientreprise.credentials[:sentry_dsn].to_s)

    return unless dsn.valid? && SENTRY_ENVIRONMENTS.include?(Rails.env)

    "#{dsn.csp_report_uri}&sentry_environment=#{Rails.env}"
  end
end
