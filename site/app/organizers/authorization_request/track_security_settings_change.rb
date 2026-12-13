class AuthorizationRequest::TrackSecuritySettingsChange < ApplicationOrganizer
  include SecurityEvent::Tracking

  tracks_security_event 'access.authorization_request_security.changed',
    target: :authorization_request,
    actor: ADMIN_ACTOR,
    computed_details: ->(context) { settings_change(context) },
    only_if: ->(context) { changed_settings(context).any? }

  organize SecurityEvent::Track

  def self.changed_settings(context)
    before = comparable(context.admin_before_attributes)
    after = comparable(context.admin_after_attributes)

    after.keys.reject { |key| before[key] == after[key] }
  end

  def self.comparable(attributes)
    attributes.merge('allowed_ips' => Array(attributes['allowed_ips']).sort)
  end

  def self.settings_change(context)
    changed = changed_settings(context)

    {
      changed_settings: changed,
      before: context.admin_before_attributes.slice(*changed),
      after: context.admin_after_attributes.slice(*changed)
    }
  end
end
