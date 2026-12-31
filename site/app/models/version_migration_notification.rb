class VersionMigrationNotification < ApplicationRecord
  BLOCKING_PERIOD = 30.days

  belongs_to :campaign, class_name: 'VersionMigrationCampaign', inverse_of: :notifications
  belongs_to :authorization_request, optional: true
  belongs_to :editor, optional: true

  def self.blocking_since(api, endpoint_uid)
    joins(:campaign)
      .where(campaign: { api:, endpoint_uid: })
      .where(created_at: BLOCKING_PERIOD.ago..)
      .where.not(authorization_request_id: nil)
      .group(:authorization_request_id)
      .maximum(:created_at)
  end

  def self.reach_by_campaign(campaigns)
    where(campaign: campaigns)
      .group(:campaign_id)
      .pluck(:campaign_id, Arel.sql('COUNT(DISTINCT email)'), Arel.sql('COUNT(DISTINCT COALESCE(authorization_request_id::text, siret))'))
      .to_h { |campaign_id, *counts| [campaign_id, counts] }
  end

  def self.for(consumption, email:, calls:)
    authorization_request = consumption.authorization_request

    new(authorization_request:, editor: consumption.editor, email:, calls:, reference: consumption.reference, **authorization_request.slice(:siret, :organization_name))
  end

  def total
    calls.values.sum
  end

  def rank
    [-total, reference]
  end
end
