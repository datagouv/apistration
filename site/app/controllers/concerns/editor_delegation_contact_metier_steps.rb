module EditorDelegationContactMetierSteps
  extend ActiveSupport::Concern

  included do
    before_action :redirect_to_verification, if: -> { @batch.requests_asking_contact_metier.empty? }, only: %i[contact_metier update_contact_metier establishments_contact_metier edit_establishment_contact_metier update_establishment_contact_metier]
    before_action :load_request_asking_contact_metier, only: %i[edit_establishment_contact_metier update_establishment_contact_metier]
  end

  def contact_metier
    return render :establishments_contact_metier unless shared_contact_metier?

    @contact_metier_form = @batch.contact_metier_form
  end

  def update_contact_metier
    return redirect_to_contact_metier unless shared_contact_metier?

    @contact_metier_form = @batch.contact_metier_form.assign(contact_metier_params)

    if @batch.update_contact_metier(@contact_metier_form)
      redirect_to editor_delegation_request_verification_path
    else
      render :contact_metier, status: :unprocessable_content
    end
  end

  def establishments_contact_metier; end

  def edit_establishment_contact_metier
    @contact_metier_form = @batch.contact_metier_form([@request_asking_contact_metier])
  end

  def update_establishment_contact_metier
    @contact_metier_form = @batch.contact_metier_form([@request_asking_contact_metier]).assign(contact_metier_params)

    if @batch.update_contact_metier(@contact_metier_form, [@request_asking_contact_metier])
      success_message(title: "Le contact métier du SIRET #{@request_asking_contact_metier.siret} est enregistré.")
      redirect_to editor_delegation_request_establishments_contact_metier_path
    else
      render :edit_establishment_contact_metier, status: :unprocessable_content
    end
  end

  private

  def shared_contact_metier?
    params[:commun].present? || @batch.contact_metier_shared_form?
  end

  def load_request_asking_contact_metier
    @request_asking_contact_metier = @batch.request_asking_contact_metier(params[:siret])

    raise ActionController::RoutingError, 'Not Found' if @request_asking_contact_metier.nil?
  end

  def redirect_to_contact_metier
    redirect_to editor_delegation_request_contact_metier_path
  end

  def redirect_to_verification
    redirect_to editor_delegation_request_verification_path
  end

  def contact_metier_params
    params.expect(editor_delegation_request: EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES)
  end
end
