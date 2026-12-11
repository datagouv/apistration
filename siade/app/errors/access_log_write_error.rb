class AccessLogWriteError < ApplicationError
  def code
    '00504'
  end

  def kind
    :service_unavailable
  end
end
