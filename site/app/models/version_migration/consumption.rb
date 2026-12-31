class VersionMigration::Consumption
  attr_reader :authorization_request

  def initialize(authorization_request, calls, old_uids)
    @authorization_request = authorization_request
    @calls = calls
    @old_uids = old_uids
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

  def organization_name
    authorization_request.organization&.display_name || "SIRET #{authorization_request.siret}"
  end

  private

  def old_calls
    @calls.values_at(*@old_uids).compact
  end
end
