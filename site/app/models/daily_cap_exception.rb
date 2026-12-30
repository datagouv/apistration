class DailyCapException < ApplicationRecord
  MAX_DURATION = 1.year
  MAX_DAILY_LIMIT = (2**31) - 1
  TRACKED_ATTRIBUTES = %w[id scope daily_limit starts_on ends_on reason comment].freeze
  REASON_REQUIRING_COMMENT = 'autre'.freeze

  belongs_to :authorization_request

  validates :daily_limit, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_DAILY_LIMIT }
  validates :starts_on, :ends_on, presence: true
  validates :reason, inclusion: { in: ->(_) { DailyCapStore.reasons.keys } }
  validates :comment, presence: true, if: -> { reason == REASON_REQUIRING_COMMENT }
  validate :scope_of_the_authorization_request_api
  validate :dated_window, if: -> { starts_on.present? && ends_on.present? }
  validate :above_default_limit, if: -> { cap_scope.present? && daily_limit.present? }
  validate :no_overlap, if: -> { starts_on.present? && ends_on.present? }

  scope :not_ended, ->(day = Date.current) { where(ends_on: day..) }

  def tracked_attributes
    attributes.slice(*TRACKED_ATTRIBUTES)
  end

  def cap_scope
    return if authorization_request.blank?

    DailyCapStore.scope_for(authorization_request.api, scope)
  end

  def state(day = Date.current)
    if day < starts_on
      :upcoming
    elsif day > ends_on
      :ended
    else
      :active
    end
  end

  private

  def scope_of_the_authorization_request_api
    errors.add(:scope, :inclusion) if authorization_request.blank? || cap_scope.nil?
  end

  def above_default_limit
    errors.add(:daily_limit, :not_above_default, default_limit: cap_scope.default_limit) if daily_limit <= cap_scope.default_limit
  end

  def no_overlap
    overlapping = self.class.where(authorization_request_id:, scope:).where(starts_on: ..ends_on, ends_on: starts_on..).where.not(id:)
    errors.add(:starts_on, :overlap) if overlapping.exists?
  end

  def dated_window
    errors.add(:ends_on, :before_start) if ends_on < starts_on
    errors.add(:ends_on, :too_far) if ends_on >= starts_on + MAX_DURATION
  end
end
