class Admin::EditorDelegationRequestsController < AdminController
  def show
    @editor = Editor.find(params.expect(:editor_id))
    @campaign = @editor.delegation_campaigns.find(params.expect(:delegation_campaign_id))
    @preview = EditorDelegationRequest::Preview.new(@campaign.editor_delegation_requests.find(params.expect(:id)))
  end
end
