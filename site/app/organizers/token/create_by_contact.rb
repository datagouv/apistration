class Token::CreateByContact < ApplicationOrganizer
  include SecurityEvent::StepTracking

  tracks_with Token::TrackCreation

  before do
    context.event = :created
    context.token_creation_source = 'contact'
    context.validation_contexts = %i[self_service manual_creation]
  end

  organize Token::SaveSelfServiceToken,
    Token::NotifyOtherContacts
end
