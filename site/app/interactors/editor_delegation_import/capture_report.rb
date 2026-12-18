class EditorDelegationImport::CaptureReport < ApplicationInteractor
  def call
    context.admin_after_attributes = counts.merge(
      'created' => context.created.size,
      'failed' => failed_sirets,
      'absent' => context.analysis.absent_requests.pluck(:siret)
    )
    context.report = report
  end

  private

  def report
    {
      'created' => context.created.size,
      'updated' => counts['update'],
      'existing_authorization' => counts['existing_authorization'],
      'discarded' => counts['rejected'] + counts['duplicate'],
      'failed' => failed_sirets,
      'closed' => closed_establishments
    }
  end

  def closed_establishments
    context.analysis.inactive_at_insee_rows.map { |row| closed_establishment(row, context.analysis.organization(row.siret)) }
  end

  def closed_establishment(row, organization)
    {
      'siret' => row.siret,
      'name' => organization&.display_name,
      'closed_on' => organization&.insee_closed_on&.iso8601,
      'reason' => row.reason || EditorDelegationImport::Analysis::UNCREATABLE_INSEE_STATES[organization.insee_state],
      'already_in_campaign' => row.request.present?
    }
  end

  def counts
    @counts ||= context.analysis.counts
  end

  def failed_sirets
    context.failures.map(&:first)
  end
end
