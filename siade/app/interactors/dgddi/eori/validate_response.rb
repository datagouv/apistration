class DGDDI::EORI::ValidateResponse < ValidateResponse
  declares_no_specific_errors!

  def call
    if http_ok?
      unknown_provider_response! if invalid_json?
    elsif http_not_found?
      resource_not_found!
    else
      unknown_provider_response!
    end
  end
end
