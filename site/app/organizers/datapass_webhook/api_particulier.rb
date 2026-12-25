module DatapassWebhook
  class APIParticulier < ApplicationOrganizer
    include ::DatapassWebhook::IgnoresOutdatedApproval

    before do
      context.api = 'particulier'
      context.authorization_request_data ||= {}
      context.modalities = context.authorization_request_data['modalities'].presence || %w[params]
    end

    organize ::DatapassWebhook::FindOrCreateUser,
      ::DatapassWebhook::FindOrCreateAuthorizationRequest,
      ::DatapassWebhook::FindOrCreateOrganization,
      ::DatapassWebhook::UpdateScopes,
      ::DatapassWebhook::CreateEditorDelegation,
      ::DatapassWebhook::CreateTokenOnValidation,
      ::DatapassWebhook::ArchiveCurrentAuthorizationRequest,
      ::DatapassWebhook::ArchiveRefusedEditorDelegationRequest,
      ::DatapassWebhook::RevokeCurrentToken,
      ::DatapassWebhook::ScheduleBrevoContactsUpdate,
      ::DatapassWebhook::ScheduleCreateFormulaireQFResourcesJob,
      ::DatapassWebhook::ScheduleAuthorizationRequestEmails,
      ::DatapassWebhook::APIParticulier::NotifyReporters
  end
end
