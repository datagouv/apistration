module DatapassWebhook::V2::IgnoresPartialRevocation
  extend ActiveSupport::Concern

  included do
    around do |organizer|
      organizer.call unless partial_revocation?
    end
  end

  private

  def partial_revocation?
    context.event == 'revoke' &&
      context.data['state'] != 'revoked' &&
      active_habilitation_of_the_request?
  end

  def active_habilitation_of_the_request?
    Array(context.data['authorizations']).any? do |habilitation|
      habilitation['state'] == 'active' &&
        habilitation['authorization_request_class'].underscore == context.model_type
    end
  end
end
