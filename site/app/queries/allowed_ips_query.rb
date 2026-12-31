class AllowedIpsQuery
  def initialize(term)
    @term = term.to_s.strip
  end

  def ip
    return if @term.include?('%')

    @ip ||= parse_ip(@term.delete("\u0000"))
  end

  def authorization_requests
    AuthorizationRequest
      .where(id: ids_by_list(AuthorizationRequestSecuritySettings, :authorization_request_id))
      .or(AuthorizationRequest.where(id: ids_by_cidrs(Token.active, :authorization_request_model_id)))
      .or(AuthorizationRequest.where(id: EditorDelegation.active.where(editor_id: editors.select(:id)).select(:authorization_request_id)))
  end

  def editors
    return Editor.none unless ip

    Editor
      .where(id: ids_by_list(Editor, :id))
      .or(Editor.where(id: ids_by_cidrs(EditorToken.active, :editor_id)))
  end

  private

  def parse_ip(entry)
    AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(entry))
  end

  def ids_by_list(model, id_column)
    model
      .where("allowed_ips <> '[]'")
      .pluck(id_column, :allowed_ips)
      .filter_map { |id, entries| id if allows_ip?(entries) }
  end

  def allows_ip?(entries)
    Array(entries).any? { |entry| parse_ip(entry)&.include?(ip) }
  end

  def ids_by_cidrs(tokens, id_column)
    tokens.where('CAST(:ip AS inet) <<= ANY(allowed_ips)', ip: ip.cidr).select(id_column)
  end
end
