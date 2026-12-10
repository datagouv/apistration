class MI::SIAF::AssociationsDossiers::BuildResource < MI::SIAF::BuildResource
  READ_KEYS = %w[demarcheTitle status decisionAt publishedAt publication].freeze

  protected

  def resource_attributes
    track_missing_keys

    {
      rna: json_body['id'],
      dossiers: json_body['records'].map { |record| dossier(record) }
    }
  end

  private

  def dossier(record)
    {
      type: record['action'],
      demarche: record['demarcheTitle'],
      statut: record['status'],
      date_depot: date(record['depositedAt']),
      date_decision: date(record['decisionAt']),
      publication_joafe: publication_joafe(record),
      type_dissolution: nil,
      date_decision_administrative: nil,
      date_decision_repressive: nil
    }
  end

  def publication_joafe(record)
    published = record['publishedAt'].present?

    {
      date: date(record['publishedAt']),
      numero_parution: (record.dig('publication', 'parutionNumber') if published),
      numero_annonce: (record.dig('publication', 'noticeNumber') if published)
    }
  end

  def track_missing_keys
    missing_keys = json_body['records'].flat_map { |record| READ_KEYS - record.keys }.uniq.sort
    return if missing_keys.empty?
    return unless premier_signalement_du_jour?(['siaf-associations-dossiers-missing-keys', *missing_keys])

    MonitoringService.instance.track_with_added_context(
      'warning',
      '[SIAF] Association filings without some expected keys',
      { rna: json_body['id'], missing_keys: }
    )
  end
end
