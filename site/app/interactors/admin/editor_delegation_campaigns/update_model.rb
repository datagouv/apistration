class Admin::EditorDelegationCampaigns::UpdateModel < ApplicationInteractor
  def call
    context.fail!(message: 'Une demande de la campagne a déjà été envoyée à DataPass') unless campaign.modifiable?

    campaign.assign_settings(context.campaign_params)
    context.fail!(message: campaign.errors.full_messages.to_sentence) unless campaign.save
  end

  private

  def campaign
    context.record
  end
end
