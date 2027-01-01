class TelexEntry < ApplicationRecord
  AUTHOR_ROLES = %w[user editor admin].freeze
  SESSION_EVENTS = %w[auth.login.attempted auth.session.closed].freeze
  AUTOMATIC_SOURCES = %w[import_superseded].freeze
  TARGETS_OF_BOTH_APIS = %w[editor editor_token].freeze
  RETENTION = 90.days

  validates :event_name, :author_email, presence: true
  validates :author_role, inclusion: { in: AUTHOR_ROLES }

  scope :recent, -> { reorder(created_at: :desc, id: :desc) }
  scope :visible_from, ->(namespace) { where(namespace: [namespace, nil]) }
  scope :expired, -> { where(created_at: ...RETENTION.ago) }

  class << self
    def record(payload, namespace:)
      return unless manual?(payload)

      details = payload.fetch(:details, {})

      create!(
        event_name: payload[:event],
        namespace: (namespace unless TARGETS_OF_BOTH_APIS.include?(payload.dig(:target, :type))),
        **author(payload[:actor], details[:impersonated_by]),
        target: without_secrets(payload[:target]),
        details: without_secrets(details.except(:impersonated_by))
      )
    end

    def event_names
      SecurityEvent.catalog['events'].select { |_, declaration| declaration['actor_types'].intersect?(AUTHOR_ROLES) }.keys - SESSION_EVENTS
    end

    def ransackable_attributes(_ = nil)
      %w[event_name author_role author_email]
    end

    def ransackable_associations(_ = nil)
      []
    end

    private

    def manual?(payload)
      AUTHOR_ROLES.include?(payload.dig(:actor, :role)) &&
        SESSION_EVENTS.exclude?(payload[:event]) &&
        AUTOMATIC_SOURCES.exclude?(payload.dig(:details, :source))
    end

    def author(actor, impersonator_email)
      return { author_role: actor[:role], author_email: actor[:email] } if impersonator_email.nil?

      { author_role: 'admin', author_email: impersonator_email, impersonated_email: actor[:email] }
    end

    def without_secrets(attributes)
      ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters).filter(attributes)
    end
  end

  def criticality
    SecurityEvent.catalog.dig('events', event_name, 'criticality')
  end

  def denied?
    details['outcome'] == 'denied'
  end
end
