class UpdateOrganizationINSEEPayloadJob < ApplicationJob
  retry_on Faraday::ServerError, wait: :polynomially_longer, attempts: Float::INFINITY
  retry_on Faraday::ConnectionFailed, wait: :polynomially_longer, attempts: Float::INFINITY
  retry_on Faraday::TooManyRequestsError, wait: :polynomially_longer, attempts: 10
  retry_on INSEEAPIAuthentication::TemporaryError, wait: :polynomially_longer, attempts: 10
  retry_on INSEESireneAPIClient::InvalidPayloadError, wait: :polynomially_longer, attempts: 10

  without_retry INSEEAPIAuthentication::AuthenticationError, Faraday::UnauthorizedError

  def perform(organization_id)
    Organization.find_by(id: organization_id)&.refresh_insee_payload!
  end
end
