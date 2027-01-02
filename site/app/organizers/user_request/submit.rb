class UserRequest::Submit < ApplicationOrganizer
  around do |organizer|
    ActiveRecord::Base.transaction { organizer.call }
  end

  organize UserRequest::SaveModel,
    UserRequest::NotifyAdmins
end
