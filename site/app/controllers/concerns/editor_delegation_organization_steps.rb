module EditorDelegationOrganizationSteps
  extend ActiveSupport::Concern

  included do
    before_action :load_organization, only: %i[edit_organization update_organization]
  end

  def organizations; end

  def edit_organization; end

  def update_organization
    if @organization.update_data_protection_officer(data_protection_officer_params)
      success_message(title: "Le délégué à la protection des données de #{@organization.name} est enregistré.")
      redirect_to editor_delegation_request_organizations_path
    else
      render :edit_organization, status: :unprocessable_content
    end
  end

  private

  def load_organization
    @organization = @batch.organization(params[:siren])

    raise ActionController::RoutingError, 'Not Found' if @organization.nil?
  end
end
