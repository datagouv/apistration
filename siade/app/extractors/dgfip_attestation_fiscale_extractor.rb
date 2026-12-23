class DGFIPAttestationFiscaleExtractor < PDFExtractor
  REFUSAL_LABEL = 'Impossible de délivrer votre attestation de régularité fiscale'.freeze

  def extract
    {
      valid:,
      error:
    }.compact
  end

  private

  def valid
    @valid ||= !page_text(first_page).match?(label_pattern(REFUSAL_LABEL))
  end

  def error
    return if valid

    :not_delivered
  end

  def first_page
    pdf_reader.pages.first
  end
end
