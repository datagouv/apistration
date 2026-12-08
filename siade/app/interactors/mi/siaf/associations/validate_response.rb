class MI::SIAF::Associations::ValidateResponse < MI::SIAF::ValidateResponse
  declares_no_specific_errors!

  private

  def record?
    payload = JSON.parse(body, symbolize_names: true)

    (payload in { id: String, title: String, state: String }) &&
      [*payload[:files]].all? { |file| file in { id: String, typeFile: String } }
  rescue JSON::ParserError
    false
  end
end
