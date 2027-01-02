class APIEntreprise::UserRequestMailerPreview < ActionMailer::Preview
  def submitted
    APIEntreprise::UserRequestMailer.with(user_request: UserRequest.last, admin: User.first).submitted
  end
end
