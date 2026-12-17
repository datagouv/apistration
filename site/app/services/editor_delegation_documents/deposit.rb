class EditorDelegationDocuments::Deposit
  NAME_FORMAT = /\A(?<siret>\d{14})(?:-(?<rank>\d+))?\.pdf\z/i
  PDF_SIGNATURE = '%PDF'.b.freeze
  OUTCOMES = %w[attached storage_failed unrecognized unknown_siret too_large over_limit].freeze

  Outcome = Data.define(:name, :siret, :status)

  def initialize(campaign, documents)
    @campaign = campaign
    @documents = documents
  end

  def call
    @documents.sort_by { |document| sort_key(document.name) }.map { |document| deposit(document) }
  end

  private

  def deposit(document)
    siret = NAME_FORMAT.match(document.name)&.[](:siret)
    status = rejection(document, siret) || attach(requests.fetch(siret), document)

    Outcome.new(name: document.name, siret:, status:)
  end

  def rejection(document, siret)
    return 'unrecognized' unless siret
    return 'unknown_siret' unless requests.key?(siret)
    return 'too_large' if document.size > EditorDelegationRequest::MAX_DOCUMENT_SIZE

    'unrecognized' unless document.read.to_s.b.start_with?(PDF_SIGNATURE)
  end

  def attach(request, document)
    names = attached_names(request)
    replaced = names.include?(document.name)
    return 'over_limit' if !replaced && names.size >= EditorDelegationRequest::MAX_DOCUMENTS

    return 'storage_failed' unless store(request, document, replaced)

    names << document.name
    'attached'
  end

  def store(request, document, replaced)
    return false if @storage_failure

    StorageUnavailable.guard do
      blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(document.read), filename: document.name, content_type: 'application/pdf')
      request.cadre_juridique_documents.attach(blob)
      purge_replaced(request, blob) if replaced
    end
    true
  rescue StorageUnavailable => e
    Sentry.capture_exception(e)
    @storage_failure = e
    false
  end

  def purge_replaced(request, blob)
    request.cadre_juridique_documents_attachments.joins(:blob).where(blob: { filename: blob.filename.to_s }).where.not(blob_id: blob.id).find_each(&:purge_later)
  end

  def attached_names(request)
    @attached_names ||= {}
    @attached_names[request.siret] ||= request.cadre_juridique_documents.to_set { |attachment| attachment.filename.to_s }
  end

  def sort_key(name)
    match = NAME_FORMAT.match(name)
    match ? [0, match[:siret], match[:rank].to_i] : [1, name, 0]
  end

  def requests
    @requests ||= @campaign.editor_delegation_requests.with_attached_cadre_juridique_documents.index_by(&:siret)
  end
end
