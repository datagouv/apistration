class ForeignIpError < ForbiddenError
  def code
    '00111'
  end
end
