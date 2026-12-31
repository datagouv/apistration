class APIEntreprise::UserRequestMailerPreview < ActionMailer::Preview
  def submitted
    APIEntreprise::UserRequestMailer.with(user_request: UserRequest.for_api('entreprise').last, admin: UserRequestSubscription.find_by!(api: 'entreprise').user).submitted
  end
end
