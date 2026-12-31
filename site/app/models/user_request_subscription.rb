class UserRequestSubscription < ApplicationRecord
  belongs_to :user

  validates :api, inclusion: { in: %w[entreprise particulier] }

  def self.notifies?(user, api:)
    user.admin? && exists?(user:, api:)
  end
end
