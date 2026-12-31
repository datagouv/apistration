class AdminActivity < ApplicationRecord
  NAMES = %w[
    impersonation_started
    impersonation_stopped
    token_banned
    token_created
    editor_token_created
    user_updated
    editor_created
    editor_updated
    editor_member_added
    editor_member_removed
    editor_contact_added
    editor_contact_updated
    editor_contact_removed
    editor_use_case_created
    editor_use_case_updated
    editor_use_case_removed
    provider_member_added
    provider_member_updated
    provider_member_removed
    provider_incident_notified
    audit_notification_created
    editor_delegation_campaign_created
    editor_delegation_campaign_updated
    editor_delegation_campaign_imported
    editor_delegation_campaign_documents_attached
    editor_delegation_campaign_deleted
    editor_delegation_request_deleted
    authorization_request_security_settings_updated
    authorization_request_suspended
    authorization_request_reactivated
    authorization_request_follow_up_updated
    authorization_request_security_problem_ignored
    authorization_request_security_problem_restored
    editor_delegation_granted
    editor_delegation_revoked
    user_request_accepted
    user_request_refused
    user_request_subscription_updated
  ].freeze

  belongs_to :admin, class_name: 'User'
  belongs_to :entity, polymorphic: true, optional: true

  validates :name, :namespace, presence: true

  scope :recent, -> { reorder(created_at: :desc) }

  def self.last_change(entity, name)
    last_changes([entity], name)[entity.id]
  end

  def self.last_changes(entities, name)
    where(entity: entities, name:)
      .where('before_attributes <> after_attributes')
      .select('DISTINCT ON (entity_id) admin_activities.*')
      .order(:entity_id, created_at: :desc)
      .includes(:admin)
      .index_by(&:entity_id)
  end

  def self.ransackable_attributes(_ = nil)
    %w[name entity_type created_at]
  end

  def self.ransackable_associations(_ = nil)
    %w[admin]
  end
end
