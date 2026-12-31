class VersionMigration::Callers
  def initialize(api, versions, calls)
    @api = api
    @old_uids = versions.old.map(&:uid)
    @calls = calls.select { |_, by_uid| by_uid.keys.intersect?(@old_uids) }
  end

  def groups
    @groups ||= callers_by_editor
      .map { |editor, callers| VersionMigration::Group.new(editor, callers) }
      .sort_by { |group| [group.editor ? 0 : 1, -group.old_total] }
  end

  def all
    @all ||= authorization_requests.reject { |authorization_request| set_aside?(authorization_request) }.map do |authorization_request|
      VersionMigration::Caller.new(authorization_request, @calls.fetch(authorization_request.id), @old_uids)
    end
  end

  def people_count
    groups.flat_map(&:people).uniq(&:key).size
  end

  def unreachable_count
    groups.flat_map { |group| group.callers.reject { |caller| group.reach?(caller) } }.uniq.size
  end

  def closed_count
    authorization_requests.count(&:closed?)
  end

  def suspended_count
    authorization_requests.count { |authorization_request| authorization_request.suspended? && !authorization_request.closed? }
  end

  private

  def callers_by_editor
    all.each_with_object(Hash.new { |groups, editor| groups[editor] = [] }) do |caller, groups|
      (caller.editors.presence || [nil]).each { |editor| groups[editor] << caller }
    end
  end

  def set_aside?(authorization_request)
    authorization_request.closed? || authorization_request.suspended?
  end

  def authorization_requests
    @authorization_requests ||= AuthorizationRequest
      .for_api(@api)
      .where(id: @calls.keys)
      .preload(:organization, :contact_technique, :demandeur, editor_delegations: { editor: %i[contacts users] })
  end
end
