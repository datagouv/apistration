class IgnoredSecurityProblem < ApplicationRecord
  DURATION = 3.months
  TRACKED_ATTRIBUTES = %w[problem reason known_facts expires_at].freeze

  belongs_to :authorization_request
  belongs_to :admin, class_name: 'User'

  validates :problem, :reason, :expires_at, presence: true

  scope :unexpired, -> { where('expires_at > ?', Time.current) }

  def covers?(facts)
    (facts - known_facts).empty?
  end
end
