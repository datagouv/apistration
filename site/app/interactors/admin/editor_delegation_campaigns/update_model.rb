class Admin::EditorDelegationCampaigns::UpdateModel < ApplicationInteractor
  def call
    refuse_frozen_campaign

    campaign.assign_settings(context.campaign_params)
    context.fail!(message: campaign.errors.full_messages.to_sentence) unless campaign.save
  end

  private

  def refuse_frozen_campaign
    context.fail!(message: campaign.frozen_reason) unless campaign.modifiable?
  end

  def campaign
    context.record
  end
end
