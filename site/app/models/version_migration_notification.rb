class VersionMigrationNotification < ApplicationRecord
  BLOCKING_PERIOD = 30.days

  belongs_to :campaign, class_name: 'VersionMigrationCampaign', inverse_of: :notifications
  belongs_to :authorization_request
  belongs_to :editor, optional: true

  delegate :external_id, :organization_name, to: :authorization_request

  def self.blocking_since(api, endpoint_uid)
    joins(:campaign)
      .where(campaign: { api:, endpoint_uid: })
      .where(created_at: BLOCKING_PERIOD.ago..)
      .group(:authorization_request_id)
      .maximum(:created_at)
  end

  def self.reach_by_campaign(campaigns)
    where(campaign: campaigns)
      .group(:campaign_id)
      .pluck(:campaign_id, Arel.sql('COUNT(DISTINCT email)'), Arel.sql('COUNT(DISTINCT authorization_request_id)'))
      .to_h { |campaign_id, *counts| [campaign_id, counts] }
  end

  def total
    calls.values.sum
  end
end
