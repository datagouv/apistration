class CspReportsController < ActionController::API
  MAX_BODY_SIZE = 16.kilobytes

  rate_limit to: 30, within: 1.minute, by: -> { request.remote_ip },
    store: Rails.application.config.rate_limit_store, scope: 'csp_reports', with: -> { head :too_many_requests }

  def create
    body = request.body.read(MAX_BODY_SIZE + 1).to_s

    return head :content_too_large if body.bytesize > MAX_BODY_SIZE

    forward(CspReport.parse(body))

    head :no_content
  end

  private

  def forward(report)
    return unless report&.valid?
    return if report.ignored?

    ForwardCspReportJob.perform_later(report.to_h)
  end
end
