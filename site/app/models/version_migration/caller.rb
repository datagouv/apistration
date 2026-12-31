class VersionMigration::Caller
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
    return delegated_editors if called_with_its_own_token?

    delegated_editors.select { |editor| calling_editor_ids.include?(editor.id) }.presence || delegated_editors
  end

  def organization_name
    authorization_request.organization&.display_name || "SIRET #{authorization_request.siret}"
  end

  private

  def delegated_editors
    @delegated_editors ||= authorization_request.editor_delegations.select { |delegation| delegation.revoked_at.nil? }.map(&:editor).sort_by(&:name)
  end

  def called_with_its_own_token?
    calling_editor_ids.include?(nil)
  end

  def calling_editor_ids
    @calling_editor_ids ||= old_calls.flat_map(&:editor_ids).uniq
  end

  def old_calls
    @calls.values_at(*@old_uids).compact
  end
end
