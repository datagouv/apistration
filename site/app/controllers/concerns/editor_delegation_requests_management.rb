module EditorDelegationRequestsManagement
  extend ActiveSupport::Concern

  included do
    layout 'minimal'

    before_action :load_editor_delegation_batch
    before_action :redirect_to_show, unless: -> { @batch.signatory?(current_user) }, except: :show
    before_action :refuse_impersonation, if: -> { true_user != current_user }, only: %i[update_data_protection_officer sign update_organization update_contact_metier update_establishment_contact_metier]
    before_action :redirect_to_confirmation, if: -> { @batch.pending_requests.empty? }, only: %i[update_data_protection_officer verification sign organizations edit_organization update_organization contact_metier update_contact_metier establishments_contact_metier edit_establishment_contact_metier update_establishment_contact_metier]

    rescue_from DatapassAPIClient::Error, EditorDelegationCampaign::DatapassFormUnavailable, with: :datapass_unavailable

    include EditorDelegationOrganizationSteps
    include EditorDelegationContactMetierSteps
  end

  class_methods do
    def local_prefixes
      ['editor_delegation_requests']
    end
  end

  def show
    if !user_signed_in?
      session[:return_to] = request.fullpath
      render :identification
    elsif !@batch.signatory?(current_user)
      render :account_mismatch, status: :forbidden
    else
      render_pending_requests
    end
  end

  def update_data_protection_officer
    if @batch.update_data_protection_officer(data_protection_officer_params)
      redirect_to_next_step
    else
      render :data_protection_officer, status: :unprocessable_content
    end
  end

  def verification
    return redirect_to_show if @batch.organizations_without_data_protection_officer.any?
    return redirect_to_contact_metier if @batch.requests_without_contact_metier.any?

    @signature = EditorDelegationBatch::Signature.new(batch: @batch, user: current_user)
  end

  def sign
    @signature = EditorDelegationBatch::Signature.new(batch: @batch, user: current_user, **signature_params)

    if @signature.save
      redirect_to_confirmation
    else
      render :verification, status: :unprocessable_content
    end
  end

  def confirmation
    @submitted_requests = @batch.submitted_requests.to_a
    render :nothing_to_submit if @submitted_requests.empty? && @batch.pending_requests.empty?
  end

  def cadre_juridique_document
    document = @batch.cadre_juridique_document(params.expect(:document_id))

    send_data document.download, filename: document.filename.to_s, type: document.content_type, disposition: :inline
  end

  private

  def render_pending_requests
    if @batch.pending_requests.empty?
      redirect_to_confirmation
    elsif @batch.data_protection_officer_shared_form?
      render :data_protection_officer
    else
      render :organizations
    end
  end

  def load_editor_delegation_batch
    @editor_delegation_request = EditorDelegationRequest.find_by_token_for(:invitation, params[:token])

    raise ActionController::RoutingError, 'Not Found' unless @editor_delegation_request&.invited_on?(editor_slug: params[:editor_slug], api: namespace.delete_prefix('api_'))

    @batch = EditorDelegationBatch.of(@editor_delegation_request)
  end

  def redirect_to_show
    redirect_to editor_delegation_request_path
  end

  def redirect_to_next_step
    @batch.requests_without_contact_metier.any? ? redirect_to_contact_metier : redirect_to(editor_delegation_request_verification_path)
  end

  def redirect_to_confirmation
    redirect_to editor_delegation_request_confirmation_path
  end

  def refuse_impersonation
    error_message(title: 'Seul le client signe sa demande, pas un administrateur qui se fait passer pour lui.')
    redirect_to_show
  end

  def datapass_unavailable
    render :datapass_unavailable, status: :service_unavailable
  end

  def signature_params
    params.expect(signature: [:terms_of_service_accepted, :data_protection_officer_informed, { included_ids: [] }])
      .to_h.symbolize_keys
  end

  def data_protection_officer_params
    params.expect(editor_delegation_request: EditorDelegationRequest::DATA_PROTECTION_OFFICER_FORM_ATTRIBUTES)
  end
end
