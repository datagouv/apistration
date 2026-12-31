class CountedDay < ApplicationRecord
  LATE_LOGS_DAYS = 2

  def self.record(day)
    find_or_initialize_by(day:).update!(counted_at: Time.current)
  end

  def self.left_to_count
    DailyCallCount.window.to_a.reverse - all.select(&:settled?).map(&:day)
  end

  def self.cover?(days)
    (days.to_a - where(day: days).pluck(:day)).empty?
  end

  def settled?
    counted_at.to_date >= day + LATE_LOGS_DAYS
  end
end
