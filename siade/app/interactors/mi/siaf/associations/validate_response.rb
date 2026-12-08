class MI::SIAF::Associations::ValidateResponse < MI::SIAF::ValidateResponse
  declares_no_specific_errors!

  private

  def record?
    JSON.parse(body, symbolize_names: true) in { id: String, title: String, state: String }
  rescue JSON::ParserError
    false
  end
end
