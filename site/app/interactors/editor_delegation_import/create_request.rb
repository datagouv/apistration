class EditorDelegationImport::CreateRequest < ApplicationInteractor
  def call
    ActiveRecord::Base.transaction { create_records }
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => e
    context.fail!(message: e.message)
  end

  private

  def create_records
    refuse_unless_open_at_insee
    context.authorization_request = AuthorizationRequest.create!(authorization_request_attributes)
    context.delegation = create_delegation
    context.editor_delegation_request = EditorDelegationRequest.create!(editor_delegation_request_attributes)
  end

  def refuse_unless_open_at_insee
    context.organization = Organization.find_or_create_by!(siret: row.siret)
    context.fail!(message: "INSEE state #{context.organization.insee_state}") unless context.organization.insee_state == 'open'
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
      intitule: datapass_data['intitule'],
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
