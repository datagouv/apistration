class ProviderIncidentNotification < ApplicationRecord
  belongs_to :admin, class_name: 'User'

  validates :namespace, inclusion: { in: %w[entreprise particulier] }
  validates :subject, :body, :provider_uid, :recipient_emails, presence: true

  before_validation :resolve_recipients, on: :create

  scope :recent, -> { order(created_at: :desc) }

  def provider_name
    "API#{namespace.classify}::Provider".constantize.find(provider_uid)&.name || provider_uid
  end

  def recipients_digest
    Digest::SHA256.hexdigest([provider_uid, *recipient_emails.sort].to_json)
  end

  private

  def resolve_recipients
    self.recipient_emails = ProviderMember.by_provider_uid([provider_uid]).fetch(provider_uid).map(&:email)
  end
end
