class AuthorizationRequest::TrackSuspension < ApplicationOrganizer
  include SecurityEvent::Tracking

  tracks_security_event 'habilitation.authorization_request.suspended',
    target: :authorization_request,
    actor: ADMIN_ACTOR,
    details_from_context: %i[reason]

  organize SecurityEvent::Track
end
