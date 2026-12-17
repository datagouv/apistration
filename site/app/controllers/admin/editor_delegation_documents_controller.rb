class Admin::EditorDelegationDocumentsController < AdminController
  include EditorDelegationCampaignStorage

  before_action :set_campaign

  def show
    attachment = ActiveStorage::Attachment.find_by!(id: params.expect(:id), name: 'cadre_juridique_documents', record_type: 'EditorDelegationRequest', record_id: @campaign.editor_delegation_requests.select(:id))

    send_data StorageUnavailable.guard { attachment.download }, filename: attachment.filename.to_s, type: 'application/pdf', disposition: 'inline'
  end

  def create
    result = Admin::EditorDelegationCampaigns::AttachDocuments.call(editor_delegation_campaign: @campaign, files: Array(params[:files]), admin: true_user, namespace:)

    if result.success?
      @outcomes = result.outcomes.group_by(&:status)
      render 'report'
    else
      error_message(title: result.message)
      redirect_to admin_editor_delegation_campaign_path(@editor, @campaign, anchor: 'documents')
    end
  end

  private

  def set_campaign
    @editor = Editor.find(params.expect(:editor_id))
    @campaign = @editor.delegation_campaigns.find(params.expect(:delegation_campaign_id))
  end
end
