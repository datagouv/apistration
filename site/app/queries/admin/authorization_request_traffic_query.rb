class Admin::AuthorizationRequestTrafficQuery
  SECTION_LABELS = {
    'volumes' => 'Volumes',
    'ips' => 'Adresses IP',
    'endpoints' => 'Endpoints et statuts',
    'temporality' => 'Rythme des appels',
    'params' => "Paramètres d'appel"
  }.freeze
  SECTIONS = SECTION_LABELS.keys.freeze
  PARAM_KEYS = %w[recipient context object].freeze
  VOLUME_COLUMNS = %w[total delegated success denied client_errors server_errors other].freeze
  IPS_LIMIT = 100
  ENDPOINTS_LIMIT = 50
  STATEMENT_TIMEOUT = '15s'.freeze
  CACHE_DURATION = 5.minutes
  LOCAL_TIME = "timestamp AT TIME ZONE 'Europe/Paris'".freeze
  MINUTE_FORMAT = "'DD/MM/YYYY HH24\\:MI'".freeze

  def initialize(authorization_request, window)
    @authorization_request = authorization_request
    @window = window
  end

  def call(section)
    raise ArgumentError, "unknown section #{section}" unless SECTIONS.include?(section)

    Rails.cache.fetch(['admin_traffic', @authorization_request.id, @window.key, section], expires_in: CACHE_DURATION) do
      with_timeout { public_send(section) }
    end
  end

  def volumes
    rows(<<~SQL.squish, bucket: @window.bucket, since: since.utc.iso8601, until: Time.current.utc.iso8601)
      WITH counts AS (#{volume_counts})
      SELECT to_char(slots.slot, #{MINUTE_FORMAT}) AS bucket,
             #{VOLUME_COLUMNS.map { |column| "COALESCE(counts.#{column}, 0) AS #{column}" }.join(', ')}
      FROM generate_series(
        date_trunc(:bucket, CAST(:since AS timestamptz) AT TIME ZONE 'Europe/Paris'),
        date_trunc(:bucket, CAST(:until AS timestamptz) AT TIME ZONE 'Europe/Paris'),
        CAST('1 ' || :bucket AS interval)
      ) AS slots(slot)
      LEFT JOIN counts ON counts.slot = slots.slot
      ORDER BY slots.slot
    SQL
  end

  def ips
    rows(<<~SQL.squish)
      SELECT ip, count(*) AS total, min(timestamp) AS first_seen_at,
             to_char(min(#{LOCAL_TIME}), #{MINUTE_FORMAT}) AS first_seen,
             to_char(max(#{LOCAL_TIME}), #{MINUTE_FORMAT}) AS last_seen,
             count(*) FILTER (WHERE status IN ('401', '403')) AS denied,
             count(*) OVER () AS distinct_total
      FROM access_logs WHERE #{scope_condition}
      GROUP BY ip ORDER BY total DESC LIMIT #{IPS_LIMIT}
    SQL
  end

  def endpoints
    rows(<<~SQL.squish)
      SELECT controller, api_version, status, count(*) AS total, count(*) OVER () AS distinct_total
      FROM access_logs WHERE #{scope_condition}
      GROUP BY controller, api_version, status ORDER BY total DESC LIMIT #{ENDPOINTS_LIMIT}
    SQL
  end

  def temporality
    {
      hours: rows("SELECT extract(hour FROM #{LOCAL_TIME})::int AS hour, count(*) AS total FROM access_logs WHERE #{scope_condition} GROUP BY 1 ORDER BY 1"),
      weekend: rows("SELECT count(*) FILTER (WHERE extract(isodow FROM #{LOCAL_TIME}) IN (6, 7)) AS weekend, count(*) AS total FROM access_logs WHERE #{scope_condition}").first,
      peak_day: peak('day'),
      peak_minute: peak('minute')
    }
  end

  def params
    PARAM_KEYS.index_with do |key|
      rows(<<~SQL.squish, key:)
        SELECT params ->> :key AS value, count(*) AS total
        FROM access_logs WHERE #{scope_condition} AND params ? :key
        GROUP BY 1 ORDER BY total DESC LIMIT 10
      SQL
    end
  end

  private

  def volume_counts
    <<~SQL.squish
      SELECT date_trunc(:bucket, #{LOCAL_TIME}) AS slot,
             count(*) AS total,
             count(*) FILTER (WHERE status LIKE '2%') AS success,
             count(*) FILTER (WHERE status IN ('401', '403')) AS denied,
             count(*) FILTER (WHERE status LIKE '4%' AND status NOT IN ('401', '403')) AS client_errors,
             count(*) FILTER (WHERE status LIKE '5%') AS server_errors,
             count(*) FILTER (WHERE status IS NULL OR NOT (status LIKE '2%' OR status LIKE '4%' OR status LIKE '5%')) AS other,
             count(*) FILTER (WHERE NOT COALESCE(#{own_tokens_condition}, false)) AS delegated
      FROM access_logs WHERE #{scope_condition}
      GROUP BY 1
    SQL
  end

  def peak(unit)
    rows(<<~SQL.squish, unit:).first
      SELECT to_char(date_trunc(:unit, #{LOCAL_TIME}), #{MINUTE_FORMAT}) AS moment, count(*) AS total
      FROM access_logs WHERE #{scope_condition}
      GROUP BY date_trunc(:unit, #{LOCAL_TIME}) ORDER BY total DESC LIMIT 1
    SQL
  end

  def scope_condition
    @scope_condition ||= ActiveRecord::Base.sanitize_sql_array(
      ["(#{[own_tokens_condition, *delegation_conditions].join(' OR ')}) AND timestamp >= ?", since]
    )
  end

  def own_tokens_condition
    ActiveRecord::Base.sanitize_sql_array(['token_id IN (?)', token_ids])
  end

  def delegation_conditions
    delegations.map do |delegation|
      ActiveRecord::Base.sanitize_sql_array([<<~SQL.squish, delegation_binds(delegation)])
        (token_id IN (:editor_token_ids) AND timestamp >= :created_at AND timestamp < :revoked_at
         AND (params ->> 'delegation_id' = :id OR btrim(COALESCE(params ->> 'delegation_id', '')) = '')
         AND (params ->> 'recipient' = :siret
              OR (:same_siren AND params ->> 'recipient' ~ '^[0-9]{14}$' AND left(params ->> 'recipient', 9) = :siren)))
      SQL
    end
  end

  def delegation_binds(delegation)
    {
      editor_token_ids: delegation.editor.tokens.ids.presence || [nil],
      created_at: delegation.created_at,
      revoked_at: delegation.revoked_at || 'infinity',
      id: delegation.id,
      siret: @authorization_request.siret,
      siren: @authorization_request.siret.to_s.first(9),
      same_siren: @authorization_request.security_settings&.accept_same_siren_recipients || false
    }
  end

  def delegations
    @authorization_request.editor_delegations.includes(:editor).where('revoked_at IS NULL OR revoked_at >= ?', since)
  end

  def since
    @since ||= @window.since
  end

  def token_ids
    @token_ids ||= @authorization_request.tokens.ids.presence || [nil]
  end

  def rows(sql, **binds)
    AccessLog.connection.select_all(ActiveRecord::Base.sanitize_sql_array([sql, binds])).to_a
  end

  def with_timeout(&)
    AccessLog.transaction do
      AccessLog.connection.execute("SET LOCAL statement_timeout = '#{STATEMENT_TIMEOUT}'")
      yield
    end
  end
end
