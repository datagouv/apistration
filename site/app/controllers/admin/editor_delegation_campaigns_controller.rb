class Admin::EditorDelegationCampaignsController < AdminController
  before_action :set_editor
  before_action :set_campaign, only: %i[show edit]

  def show
    @overview = EditorDelegationCampaign::Overview.new(@campaign)

    respond_to do |format|
      format.html { @establishments = filtered_establishments_page }
      format.csv { send_data EditorDelegationCampaignCsvFormatter.new(@overview.rows).to_csv, filename: "campagne-#{@editor.name.parameterize}-#{@campaign.name.parameterize}-#{Date.current}.csv", type: 'text/csv' }
    end
  end

  def new
    @campaign = @editor.delegation_campaigns.build(api: @editor.serves_api?(namespace) ? namespace : @editor.apis.first)
  end

  def edit
    return if @campaign.modifiable?

    error_message(title: 'Campagne non modifiable', description: 'Une demande de la campagne a déjà été envoyée à DataPass')
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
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

  def update
    result = Admin::EditorDelegationCampaigns::Update.call(editor: @editor, record_id: params.expect(:id), campaign_params:, admin: true_user, namespace:)
    @campaign = result.record

    return render_failed_update(result.message) if result.failure?

    success_message(title: 'Campagne modifiée')
    redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
  end

  def destroy
    result = Admin::EditorDelegationCampaigns::Destroy.call(editor: @editor, record_id: params.expect(:id), confirmation: params[:confirmation], admin: true_user, namespace:)

    if result.success?
      success_message(title: 'Campagne supprimée')
      redirect_to campaigns_tab_path
    else
      error_message(title: 'Campagne non supprimée', description: result.message)
      redirect_to failed_change_path(result.record)
    end
  end

  private

  def filtered_establishments_page
    @filter = EditorDelegationCampaign::EstablishmentsFilter.from_params(params)
    @overview.page(params[:page], @filter)
  end

  def render_failed_update(message)
    if @campaign&.modifiable?
      error_message(title: 'Erreur lors de la modification de la campagne', description: message)
      flash.discard(:error)
      render 'edit', status: :unprocessable_content
    else
      error_message(title: 'Campagne non modifiée', description: message)
      redirect_to failed_change_path(@campaign)
    end
  end

  def failed_change_path(campaign)
    campaign ? admin_editor_delegation_campaign_path(@editor, campaign) : campaigns_tab_path
  end

  def campaigns_tab_path
    admin_editor_path(@editor, onglet: EditorDelegationCampaignsHelper::DELEGATION_CAMPAIGNS_TAB)
  end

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
