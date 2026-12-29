class AuthorizationRequest::TrackReactivation < ApplicationOrganizer
  include SecurityEvent::Tracking

  tracks_security_event 'habilitation.authorization_request.reactivated',
    target: :authorization_request,
    actor: ADMIN_ACTOR,
    details_from_context: %i[reason suspended_at banned_jtis]

  organize SecurityEvent::Track
end
