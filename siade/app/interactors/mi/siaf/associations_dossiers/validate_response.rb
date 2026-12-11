class MI::SIAF::AssociationsDossiers::ValidateResponse < MI::SIAF::ValidateResponse
  declares_no_specific_errors!

  private

  def record?
    payload = JSON.parse(body, symbolize_names: true)

    (payload in { id: String, records: Array }) &&
      payload[:records].all? { |dossier| dossier in { action: String, depositedAt: String } }
  rescue JSON::ParserError
    false
  end
end
