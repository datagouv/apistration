class INPI::RNE::Company::ValidateResponse < ValidateResponse
  declares_no_specific_errors!

  def call
    resource_not_found! if http_not_found?
    provider_unavailable! if http_ok? && invalid_json?
    return if http_ok?

    provider_internal_error! if http_internal_error?
    rate_limited! if http_too_many_requests?

    unknown_provider_response!
  end
end
