class VersionMigration::Audience
  def initialize(api, versions, calls)
    @api = api
    @old_uids = versions.old.map(&:uid)
    @calls = calls.select { |_, by_uid| by_uid.keys.intersect?(@old_uids) }
  end

  def groups
    @groups ||= consumptions_by_editor
      .map { |editor, consumptions| VersionMigration::Group.new(editor, consumptions) }
      .sort_by { |group| [group.editor ? 0 : 1, -group.old_total] }
  end

  def consumptions
    @consumptions ||= authorization_requests.reject { |authorization_request| set_aside?(authorization_request) }.map do |authorization_request|
      VersionMigration::Consumption.new(authorization_request, @calls.fetch(authorization_request.id), @old_uids)
    end
  end

  def people_count
    groups.flat_map(&:people).uniq(&:key).size
  end

  def set_aside_count
    authorization_requests.count { |authorization_request| set_aside?(authorization_request) }
  end

  private

  def consumptions_by_editor
    consumptions.each_with_object(Hash.new { |groups, editor| groups[editor] = [] }) do |consumption, groups|
      (consumption.editors.presence || [nil]).each { |editor| groups[editor] << consumption }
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
