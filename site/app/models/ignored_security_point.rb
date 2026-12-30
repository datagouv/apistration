class IgnoredSecurityPoint < ApplicationRecord
  DURATION = 3.months
  TRACKED_ATTRIBUTES = %w[point reason known_facts expires_at].freeze

  belongs_to :authorization_request
  belongs_to :admin, class_name: 'User'

  validates :point, :reason, :expires_at, presence: true

  scope :unexpired, -> { where('expires_at > ?', Time.current) }

  def covers?(facts)
    (facts - known_facts).empty?
  end
end
