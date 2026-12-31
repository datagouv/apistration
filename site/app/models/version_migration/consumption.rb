class VersionMigration::Consumption
  attr_reader :authorization_request, :notified_at

  delegate :organization_name, :external_id, :siret, to: :authorization_request

  def initialize(authorization_request, calls, old_uids, notified_at: nil)
    @authorization_request = authorization_request
    @calls = calls
    @old_uids = old_uids
    @notified_at = notified_at
  end

  def total(uid)
    @calls[uid]&.total || 0
  end

  def old_total
    old_calls.sum(&:total)
  end

  def last_old_call_on
    old_calls.map(&:last_at).max.in_time_zone.to_date
  end

  def editors
    authorization_request.editor_delegations.select { |delegation| delegation.revoked_at.nil? }.map(&:editor).sort_by(&:name)
  end

  def reachable_editor?
    editors.any? { |editor| VersionMigration::EditorAddresses.new(editor).any? }
  end

  def blocked?
    notified_at.present?
  end

  def blocked_until
    (notified_at + VersionMigrationNotification::BLOCKING_PERIOD).to_date
  end

  def reference
    external_id.present? ? "Habilitation DataPass n° #{external_id}" : "Demande pas encore déposée sur DataPass (SIRET #{siret})"
  end

  private

  def old_calls
    @calls.values_at(*@old_uids).compact
  end
end
