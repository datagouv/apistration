class EditorDelegationImport::Run < ApplicationInteractor
  def call
    analyse
    start_report
    analysis.rows_with('create').each { |row| create(row) }
    analysis.rows_with('update').each { |row| update_contacts(row) }
    mark_present_requests_imported
  end

  private

  def analyse
    context.analysis = EditorDelegationImport::Analysis.new(campaign, context.rows, verified: true)
    context.fail!(message: analysis.error) if analysis.error
  end

  def update_contacts(row)
    row.request.update!(contact_email: row.contact_email, imported_data: row.data)
  end

  def start_report
    context.imported_at = Time.current
    context.created = []
    context.failures = []
  end

  def create(row)
    creation = EditorDelegationImport::CreateRequest.call(**creation_context(row))
    return context.failures << [row.siret, creation.message] if creation.failure?

    track_grant(creation.delegation)
    context.created << creation.editor_delegation_request
  end

  def creation_context(row)
    { editor_delegation_campaign: campaign, row:, datapass_data:, imported_at: context.imported_at }
  end

  def track_grant(delegation)
    EditorDelegation::TrackGrant.call(delegation:, delegation_source: 'admin_import', admin: context.admin)
  end

  def mark_present_requests_imported
    analysis.present_requests.each { |request| request.update!(imported_at: context.imported_at) }
    campaign.update!(last_imported_at: context.imported_at)
  end

  def datapass_data
    @datapass_data ||= campaign.datapass_data
  end

  def analysis
    context.analysis
  end

  def campaign
    context.editor_delegation_campaign
  end
end
