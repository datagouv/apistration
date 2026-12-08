module DocumentStorage
  def self.current
    s3_credentials = Siade.credentials.fetch(:s3_credentials, nil)

    s3_credentials.present? ? S3.new(s3_credentials) : Swift.new
  end
end
