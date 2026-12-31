class DailyCapExceededError < ApplicationError
  def initialize(limit = nil, reset_at = nil, retry_in = nil)
    @limit = limit
    @reset_at = reset_at
    @retry_in = retry_in
  end

  def code
    '00431'
  end

  def meta
    { limite_journaliere: @limit, reinitialisation: @reset_at&.iso8601, retry_in: @retry_in }.compact
  end

  def kind
    :too_many_requests
  end
end
