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
      'failed' => failed_sirets
    }
  end

  def counts
    @counts ||= context.analysis.counts
  end

  def failed_sirets
    context.failures.map(&:first)
  end
end
