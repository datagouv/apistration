class APIParticulier::UserRequestMailerPreview < ActionMailer::Preview
  def submitted
    APIParticulier::UserRequestMailer.with(user_request: UserRequest.last, admin: User.first).submitted
  end
end
