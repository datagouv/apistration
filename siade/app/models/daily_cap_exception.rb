class DailyCapException < ApplicationRecord
  belongs_to :authorization_request

  scope :covering, ->(day) { where(starts_on: ..day, ends_on: day..) }
end
