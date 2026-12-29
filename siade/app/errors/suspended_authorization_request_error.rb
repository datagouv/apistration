class SuspendedAuthorizationRequestError < ForbiddenError
  def code
    '00110'
  end
end
