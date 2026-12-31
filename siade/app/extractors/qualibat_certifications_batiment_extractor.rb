class QUALIBATCertificationsBatimentExtractor < PDFExtractor
  class PDFNotSupported < StandardError
    attr_reader :kind

    def initialize(kind)
      @kind = kind
      super
    end
  end

  EMISSION_LABELS = ['ÉDITÉ LE', 'Edité le'].freeze
  END_OF_VALIDITY_LABELS = ['VALABLE JUSQU\'AU', 'Valable du', 'Validité du'].freeze

  def extract
    check_pdf_type!

    {
      date_emission:,
      date_fin_validite:,
      entity: {
        assurance_responsabilite_travaux:,
        assurance_responsabilite_civile:,
        certifications:
      }
    }
  end

  private

  def date_emission
    extract_date(EMISSION_LABELS)
  end

  def date_fin_validite
    extract_date(END_OF_VALIDITY_LABELS)
  end

  def assurance_responsabilite_travaux
    assurances[:assurance_responsabilite_travaux]
  end

  def assurance_responsabilite_civile
    assurances[:assurance_responsabilite_civile]
  end

  def certifications
    @certifications ||= QUALIBATCertificationsBatiment::CertificationsExtractor.initialize_with_reader(pdf_reader, page_texts:).extract
  end

  def extract_date(identifiers)
    identifiers.each do |date_identifier|
      date_chunk = date_chunks.find { |chunk| chunk.match?(label_pattern(date_identifier)) }

      next if date_chunk.blank?

      raw_date = date_chunk.split.last.strip

      return Date.parse(raw_date)
    end
  end

  def assurances
    @assurances ||= QUALIBATCertificationsBatiment::InsurancesExtractor.initialize_with_reader(pdf_reader, page_texts:).extract
  end

  def check_pdf_type!
    {
      amiante: 'TRAITEMENT DE L\'AMIANTE',
      permeabilite_air: 'MESURES DE LA PERMÉABILITE A L\'AIR',
      metallerie_feu: 'MÉTALLERIE FEU',
      reseaux_aerauliques: 'RÉSEAUX AÉRAULIQUES',
      traitement_bois: 'TRAITEMENT DES BOIS',
      cordistes: 'CORDISTES',
      verification_mesures_systemes_ventilation: 'VÉRIFICATIONS ET MESURES DES SYSTÈMES DE VENTILATION'
    }.each do |kind, identifier|
      raise PDFNotSupported, kind if page_text(first_page_with_text).match?(label_pattern(identifier))
    end

    extract_certifications!
  end

  def extract_certifications!
    certifications
  end

  def date_chunks
    @date_chunks ||= first_page_chunks.flat_map { |chunk| chunk.split(/(?=#{date_label_pattern})/) }
  end

  def date_label_pattern
    Regexp.union((EMISSION_LABELS + END_OF_VALIDITY_LABELS).map { |label| label_pattern(label) })
  end

  def first_page_chunks
    @first_page_chunks ||= page_lines(first_page_with_text)
  end
end
