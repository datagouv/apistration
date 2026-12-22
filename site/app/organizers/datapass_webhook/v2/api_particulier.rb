module DatapassWebhook::V2
  class APIParticulier < ApplicationOrganizer
    include IgnoresPartialRevocation

    before do
      context.api = 'particulier'
    end

    organize ::DatapassWebhook::AdaptV2ToV1,
      ::DatapassWebhook::APIParticulier
  end
end
