class Admin::EditorDelegationCampaignsController < AdminController
  before_action :set_editor
  before_action :set_campaign, only: %i[show]

  def show
    @overview = EditorDelegationCampaign::Overview.new(@campaign)

    respond_to do |format|
      format.html
      format.csv { send_data EditorDelegationCampaignCsvFormatter.new(@overview.rows).to_csv, filename: "campagne-#{@editor.name.parameterize}-#{@campaign.datapass_form_uid}-#{Date.current}.csv", type: 'text/csv' }
    end
  end

  def new
    @campaign = @editor.delegation_campaigns.build(api: @editor.serves_api?(namespace) ? namespace : @editor.apis.first)
  end

  def preview
    @campaign = EditorDelegationCampaign.build_for(@editor, campaign_params)

    render partial: 'preview', locals: { campaign: @campaign }
  end

  def create
    result = Admin::EditorDelegationCampaigns::Create.call(editor: @editor, campaign_params:, admin: true_user, namespace:)
    @campaign = result.editor_delegation_campaign

    if result.success?
      success_message(title: 'Campagne créée')
      redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
    else
      error_message(title: 'Erreur lors de la création de la campagne')
      render 'new', status: :unprocessable_content
    end
  end

  private

  def set_editor
    @editor = Editor.find(params.expect(:editor_id))
  end

  def set_campaign
    @campaign = @editor.delegation_campaigns.find(params.expect(:id))
  end

  def campaign_params
    params.expect(editor_delegation_campaign: EditorDelegationCampaign::SETTINGS)
  end
end
