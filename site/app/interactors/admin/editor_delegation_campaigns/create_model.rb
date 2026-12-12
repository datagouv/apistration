class Admin::EditorDelegationCampaigns::CreateModel < ApplicationInteractor
  TRACKED_ATTRIBUTES = %w[api datapass_form_uid cadre_juridique_url cadre_juridique_document_required technical_contact_from_editor].freeze

  def call
    context.editor_delegation_campaign = campaign
    context.fail!(message: campaign.errors.full_messages.to_sentence) unless campaign.save

    context.admin_after_attributes = campaign.attributes.slice(*TRACKED_ATTRIBUTES)
  end

  private

  def campaign
    @campaign ||= EditorDelegationCampaign.build_for(context.editor, context.campaign_params)
  end
end
