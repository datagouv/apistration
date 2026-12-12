class Admin::EditorDelegationCampaigns::CreateModel < ApplicationInteractor
  def call
    context.editor_delegation_campaign = campaign
    context.fail!(message: campaign.errors.full_messages.to_sentence) unless campaign.save

    context.admin_after_attributes = campaign.attributes.slice(*EditorDelegationCampaign::SETTINGS)
  end

  private

  def campaign
    @campaign ||= EditorDelegationCampaign.build_for(context.editor, context.campaign_params)
  end
end
