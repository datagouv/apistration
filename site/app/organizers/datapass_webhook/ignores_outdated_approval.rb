module DatapassWebhook::IgnoresOutdatedApproval
  extend ActiveSupport::Concern

  included do
    around do |organizer|
      organizer.call unless outdated_approval?
    end
  end

  private

  def outdated_approval?
    %w[approve validate].include?(context.event) &&
      AuthorizationRequest.closed.exists?(external_id: datapass_id, last_update: Time.zone.at(context.fired_at.to_i)..)
  end

  def datapass_id
    context.model_id || context.data['pass']['id']
  end
end
