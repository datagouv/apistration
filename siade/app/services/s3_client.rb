class S3Client
  def self.build(credentials)
    Aws::S3::Client.new(
      endpoint: credentials[:endpoint],
      region: credentials[:region],
      access_key_id: credentials[:access_key_id],
      secret_access_key: credentials[:secret_access_key],
      force_path_style: true
    )
  end
end
