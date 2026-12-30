class CallingIp < ApplicationRecord
  WINDOW_IN_DAYS = 90
  COVERAGE_TOLERANCE_IN_DAYS = 3
  FRENCH_COUNTRY_CODES = %w[FR RE GP MQ GF YT NC PF PM BL MF WF TF].freeze

  belongs_to :authorization_request

  scope :in_window, -> { where(day: window) }

  def self.window
    (WINDOW_IN_DAYS.days.ago.to_date..Date.yesterday)
  end

  def self.covers_window?
    first_day = in_window.minimum(:day)

    first_day.present? && first_day <= window.begin + COVERAGE_TOLERANCE_IN_DAYS
  end

  def self.countries_known?
    in_window.where.not(country_code: nil).exists?
  end

  def self.within(term)
    range = AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(term.to_s.strip))
    return none if range.nil?

    in_window.where(ip: in_window.distinct.pluck(:ip).select { |ip| AllowedIpsValidator.parse(ip).then { |address| address && range.include?(address) } })
  end
end
