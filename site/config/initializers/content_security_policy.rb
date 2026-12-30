Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self, 'https://stats.data.gouv.fr'
    policy.style_src :self, :unsafe_inline
    policy.img_src :self, :data, 'https://stats.data.gouv.fr'
    policy.font_src :self, :data
    policy.connect_src :self, 'https://stats.data.gouv.fr'
    policy.worker_src :self
    policy.form_action :self, -> { ProConnectConfig.origin }
    policy.object_src :none
    policy.base_uri :self
    policy.frame_ancestors :self
    policy.report_uri '/csp_reports'
  end

  config.content_security_policy_report_only = Rails.env.production?
end

Rails.application.config.to_prepare do
  GoodJob::ApplicationController.content_security_policy_report_only(false)
  GoodJob::ApplicationController.content_security_policy do |policy|
    policy.default_src :self
    policy.connect_src :self
    policy.base_uri :none
    policy.font_src :self
    policy.img_src :self, :data
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self
    policy.form_action :self
    policy.frame_ancestors :none
  end
end

Rails.application.config.middleware.move_before ActionDispatch::ShowExceptions, ActionDispatch::ContentSecurityPolicy::Middleware unless Rails.env.development?
