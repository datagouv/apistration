class DailyCapExceededError < ApplicationError
  def initialize(limit = nil, reset_at = nil)
    @limit = limit
    @reset_at = reset_at
  end

  def code
    '00431'
  end

  def meta
    { limite_journaliere: @limit, reinitialisation: @reset_at&.iso8601 }.compact
  end

  def kind
    :too_many_requests
  end
end
