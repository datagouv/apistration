class Admin::EditorDelegationRequestsController < AdminController
  before_action :set_editor

  def show
    @campaign = @editor.delegation_campaigns.find(params.expect(:delegation_campaign_id))
    @preview = EditorDelegationRequest::Preview.new(@campaign.editor_delegation_requests.find(params.expect(:id)))
  end

  def destroy
    result = Admin::EditorDelegationRequests::Destroy.call(editor: @editor, campaign_id: params.expect(:delegation_campaign_id), record_id: params.expect(:id), admin: true_user, namespace:)

    if result.success?
      success_message(title: 'Établissement supprimé', description: "La demande du SIRET #{result.record.siret} a été supprimée")
    else
      error_message(title: 'Établissement non supprimé', description: result.message)
    end

    redirect_to campaign_path(result.campaign)
  end

  private

  def set_editor
    @editor = Editor.find(params.expect(:editor_id))
  end

  def campaign_path(campaign)
    return admin_editor_path(@editor, onglet: EditorDelegationCampaignsHelper::DELEGATION_CAMPAIGNS_TAB) unless campaign

    admin_editor_delegation_campaign_path(@editor, campaign, anchor: 'establishments')
  end
end
