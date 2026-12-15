module DatapassWebhook
  class APIEntreprise < ApplicationOrganizer
    include ::DatapassWebhook::IgnoresOutdatedApproval

    before do
      context.api = 'entreprise'
    end

    organize ::DatapassWebhook::FindOrCreateUser,
      ::DatapassWebhook::FindOrCreateAuthorizationRequest,
      ::DatapassWebhook::FindOrCreateOrganization,
      ::DatapassWebhook::UpdateScopes,
      ::DatapassWebhook::CreateEditorDelegation,
      ::DatapassWebhook::CreateTokenOnValidation,
      ::DatapassWebhook::ArchivePreviousAuthorizationRequest,
      ::DatapassWebhook::ArchiveCurrentAuthorizationRequest,
      ::DatapassWebhook::ArchiveRefusedEditorDelegationRequest,
      ::DatapassWebhook::RevokeCurrentToken,
      ::DatapassWebhook::ScheduleBrevoContactsUpdate,
      ::DatapassWebhook::ScheduleAuthorizationRequestEmails
  end
end
