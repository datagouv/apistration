class EditorDelegationDocuments::Upload
  IGNORED_ENTRY = %r{(\A|/)(__MACOSX/|\.)}

  Document = Data.define(:name, :size, :reader) do
    def read
      reader.call
    end
  end

  def self.documents(files)
    files.compact_blank.flat_map { |file| zip?(file) ? zip_documents(file) : [file_document(file)] }
  end

  def self.zip?(file)
    File.extname(file.original_filename).casecmp?('.zip')
  end

  def self.file_document(file)
    Document.new(name: File.basename(file.original_filename), size: file.size, reader: -> { file.tap(&:rewind).read })
  end

  def self.zip_documents(file)
    content = file.tap(&:rewind).read
    raise Zip::Error, 'archive vide' if content.empty?

    zip = Zip::File.open_buffer(content)
    zip.select { |entry| entry.file? && !IGNORED_ENTRY.match?(entry.name) }.map { |entry| zip_entry_document(entry) }
  end

  def self.zip_entry_document(entry)
    content = entry.get_input_stream.read if entry.size <= EditorDelegationRequest::MAX_DOCUMENT_SIZE
    Document.new(name: File.basename(entry.name.dup.force_encoding(Encoding::UTF_8).scrub), size: entry.size, reader: -> { content })
  end
end
