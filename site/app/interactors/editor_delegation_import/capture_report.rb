class EditorDelegationImport::CaptureReport < ApplicationInteractor
  def call
    context.admin_after_attributes = context.analysis.counts.merge(
      'created' => context.created.size,
      'failed' => context.failures.map(&:first),
      'absent' => context.analysis.absent_requests.pluck(:siret)
    )
  end
end
