class EditorDelegationImport::CreateRequest < ApplicationInteractor
  def call
    ActiveRecord::Base.transaction { create_records }

    UpdateOrganizationINSEEPayloadJob.perform_later(context.organization.id) if context.organization.previously_new_record?
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    context.fail!(message: e.message)
  end

  private

  def create_records
    context.organization = Organization.find_or_create_by!(siret: row.siret)
    context.authorization_request = AuthorizationRequest.create!(authorization_request_attributes)
    context.delegation = create_delegation
    context.editor_delegation_request = EditorDelegationRequest.create!(editor_delegation_request_attributes)
  end

  def create_delegation
    EditorDelegation.create!(editor: campaign.editor, authorization_request: context.authorization_request, created_via: 'editor_delegation_import')
  end

  def editor_delegation_request_attributes
    {
      editor_delegation_campaign: campaign,
      siret: row.siret,
      contact_email: row.contact_email,
      imported_data: row.data,
      imported_at: context.imported_at,
      authorization_request: context.authorization_request
    }
  end

  def authorization_request_attributes
    {
      api: campaign.api,
      demarche: campaign.datapass_form_uid,
      siret: row.siret,
      status: 'draft',
      intitule: datapass_data['intitule'] || campaign.datapass_form_name,
      description: datapass_data['description'],
      scopes: DatapassScopes.normalize(Array(datapass_data['scopes']))
    }
  end

  def datapass_data
    context.datapass_data
  end

  def campaign
    context.editor_delegation_campaign
  end

  def row
    context.row
  end
end
