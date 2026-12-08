class UpdateBrevoContactsJob < ApplicationJob
  retry_on Faraday::Error, wait: :polynomially_longer, attempts: 10

  def perform(authorization_request_id)
    authorization_request = AuthorizationRequest.find(authorization_request_id)

    DatapassWebhook::UpdateBrevoContacts.call(authorization_request:)
  end
end
