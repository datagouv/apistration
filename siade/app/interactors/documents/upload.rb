class Documents::Upload < ApplicationInteractor
  raises HostingServiceError

  before do
    context.errors ||= []
  end

  def call
    context.url = upload_document
    context.url_expires_in = file_expired_in
  rescue *storage.hosting_errors
    context.errors << HostingServiceError.new
    context.fail!
  end

  def upload_document
    storage.upload(document_path, file_content, expires_in: file_expired_in)
  end

  def file_content
    context.content
  end

  def filename
    "#{context.filename}.#{context.file_type}"
  end

  def document_path
    @document_path ||= [timestamp_string, secure_token, filename].compact.join('-')
  end

  def timestamp_string
    @timestamp_string ||= Time.now.to_i.to_s
  end

  def secure_token
    @secure_token ||= SecureRandom.hex(20)
  end

  def file_expired_in
    context.expires_in
  end

  def storage
    @storage ||= DocumentStorage.current
  end
end
