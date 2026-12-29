class Admin::AuthorizationRequests::UpdateSecuritySettingsModel < ApplicationInteractor
  def call
    settings.assign_attributes(submitted_attributes)

    context.fail! unless settings.save

    context.admin_after_attributes = tracked_attributes
  end

  private

  def settings
    context.security_settings
  end

  def tracked_attributes
    settings.attributes.slice(*context.admin_before_attributes.keys)
  end

  def submitted_attributes
    {
      allowed_ips:,
      rate_limit_per_minute: params[:rate_limit_per_minute].presence,
      accept_same_siren_recipients: params[:accept_same_siren_recipients] == '1',
      allow_foreign_ips: params[:allow_foreign_ips] == '1'
    }
  end

  def params
    context.security_settings_params
  end

  def allowed_ips
    params[:allowed_ips].to_s.split(/[,\s]+/).compact_blank.uniq
  end
end
