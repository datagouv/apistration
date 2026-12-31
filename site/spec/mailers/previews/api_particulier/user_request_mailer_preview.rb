class APIParticulier::UserRequestMailerPreview < ActionMailer::Preview
  def submitted
    APIParticulier::UserRequestMailer.with(user_request: UserRequest.for_api('particulier').last, admin: UserRequestSubscription.find_by!(api: 'particulier').user).submitted
  end
end
