class VersionMigrationCampaign < ApplicationRecord
  belongs_to :admin, class_name: 'User'
  has_many :notifications, class_name: 'VersionMigrationNotification', foreign_key: :campaign_id, inverse_of: :campaign, dependent: :restrict_with_exception

  validates :api, inclusion: { in: %w[entreprise particulier] }
  validates :endpoint_uid, :endpoint_title, :subject, :body, presence: true

  scope :recent, -> { order(created_at: :desc) }
end
