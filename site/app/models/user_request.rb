class UserRequest < ApplicationRecord
  self.inheritance_column = :kind

  STATUSES = %w[pending accepted refused replaced withdrawn].freeze

  belongs_to :target, polymorphic: true
  belongs_to :requester, class_name: 'User'
  belongs_to :reviewer, class_name: 'User', optional: true

  validates :kind, presence: true
  validates :api, inclusion: { in: %w[entreprise particulier] }
  validates :status, inclusion: { in: STATUSES }
  validates :refusal_reason, presence: true, if: :refused?

  normalizes :refusal_reason, with: ->(reason) { reason.strip.presence }

  scope :pending, -> { where(status: 'pending') }
  scope :for_api, ->(api) { where(api:) }

  def self.last_for(target)
    where(target:).where.not(status: %w[replaced withdrawn]).order(created_at: :desc).first
  end

  def self.close_pending!(target, status:)
    pending.where(target:).find_each { |request| request.update!(status:) }
  end

  def pending?
    status == 'pending'
  end

  def refused?
    status == 'refused'
  end

  def replace_pending!
    self.class.close_pending!(target, status: 'replaced')
  end
end
