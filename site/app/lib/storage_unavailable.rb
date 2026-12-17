require 'aws-sdk-s3'

class StorageUnavailable < StandardError
  FAILURES = [
    ActiveStorage::Error,
    ActiveRecord::RecordInvalid,
    ActiveRecord::RecordNotSaved,
    SystemCallError,
    Net::HTTPBadResponse,
    Aws::Errors::ChecksumError,
    Aws::Errors::ServiceError,
    Aws::Errors::MissingCredentialsError,
    Seahorse::Client::NetworkingError
  ].freeze

  def self.guard
    yield
  rescue *FAILURES => e
    raise new(e.message)
  end
end
