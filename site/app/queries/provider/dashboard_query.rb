class Provider::DashboardQuery # rubocop:disable Metrics/ClassLength
  def initialize(provider, filter)
    @provider = provider
    @filter = filter
  end

  # cards 545 / 546 / 550
  def total_calls = @total_calls ||= scoped.sum(:appels_totaux)
  def unique_calls = @unique_calls ||= scoped.sum(:appels_uniques)
  def cached_calls = @cached_calls ||= scoped.sum(:appels_cache)

  # card 551
  def evolution
    @evolution ||= time_series(coalesce_sum(:appels_totaux), coalesce_sum(:appels_uniques), coalesce_sum(:appels_cache))
      .map { |row| { bucket: row[0], total: row[1].to_i, unique: row[2].to_i, cached: row[3].to_i } }
  end

  # card 552
  def per_endpoint
    @per_endpoint ||= merge_rows(
      per_api(coalesce_sum(:appels_totaux), coalesce_sum(:appels_uniques), coalesce_sum(:appels_cache))
        .map { |row| { endpoint: endpoint_title(row[0]), total: row[1].to_i, unique: row[2].to_i, cached: row[3].to_i } },
      key: :endpoint,
      sum_keys: %i[total unique cached]
    )
  end

  # cards 613 / 614 / 625
  def evolution_per_endpoint(metric)
    @evolution_per_endpoint ||= {}
    @evolution_per_endpoint[metric] ||= per_endpoint_time_series(coalesce_sum(ENDPOINT_METRIC_COLUMNS.fetch(metric)))
  end

  def evolution_per_endpoint_series(metric, &)
    build_series(evolution_per_endpoint(metric), &)
  end

  # cards 555..560
  def success_breakdown
    @success_breakdown ||= success_counts(*scoped.pick(*success_aggregates))
  end

  # card 561
  def evolution_success
    @evolution_success ||= time_series(*success_aggregates)
      .map { |row| { bucket: row[0], success: row[1].to_i, not_found: row[2].to_i, errors: row[3].to_i } }
  end

  # card 562
  def success_per_endpoint
    @success_per_endpoint ||= merge_rows(
      success_per_controller.map { |row| row.merge(endpoint: endpoint_title(row[:controller])) },
      key: :endpoint,
      sum_keys: %i[success not_found errors]
    )
  end

  def success_per_modality
    @success_per_modality ||= merge_rows(success_per_endpoint_and_modality, key: :modality, sum_keys: %i[success not_found errors total])
      .sort_by { |row| modality_rank(row) }
  end

  def success_per_endpoint_and_modality
    @success_per_endpoint_and_modality ||= filter.modalities_by_controller.slice(*requested_controllers)
      .map { |controller, modality| success_of(controller).merge(endpoint: endpoint_title(controller), modality:) }
      .sort_by { |row| [row[:endpoint], modality_rank(row)] }
  end

  # card 563
  def avg_duration
    @avg_duration ||= weighted_avg(scoped.pick(weighted_duration_sum_sql, weighted_duration_weight_sql))
  end

  # card 564
  def avg_duration_evolution
    @avg_duration_evolution ||= time_series(weighted_duration_sum_sql, weighted_duration_weight_sql)
      .map { |row| { bucket: row[0], value: weighted_avg([row[1], row[2]]) } }
  end

  # card 565
  def avg_duration_per_endpoint # rubocop:disable Metrics/AbcSize
    @avg_duration_per_endpoint ||= per_api(weighted_duration_sum_sql, weighted_duration_weight_sql)
      .map { |row| { endpoint: endpoint_title(row[0]), w_sum: row[1].to_f, w_weight: row[2].to_f } }
      .group_by { |r| r[:endpoint] }
      .map { |endpoint, rows| { endpoint:, value: weighted_avg([rows.sum { |r| r[:w_sum] }, rows.sum { |r| r[:w_weight] }]) } }
  end

  def total_consumers
    @total_consumers ||= scoped.select('COUNT(DISTINCT source_id)').pick(Arel.sql('COUNT(DISTINCT source_id)')).to_i
  end

  def france_connect_consumers
    @france_connect_consumers ||= scoped
      .where(source_type: 'france_connect')
      .select('COUNT(DISTINCT source_id)')
      .pick(Arel.sql('COUNT(DISTINCT source_id)')).to_i
  end

  def consumers_evolution
    @consumers_evolution ||= scoped
      .group(date_trunc_sql)
      .order(Arel.sql(date_trunc_sql))
      .pluck(Arel.sql(date_trunc_sql), Arel.sql('COUNT(DISTINCT source_id)'))
      .map { |bucket, value| { bucket:, value: value.to_i } }
  end

  def consumers_evolution_per_endpoint
    @consumers_evolution_per_endpoint ||= per_endpoint_time_series(Arel.sql('COUNT(DISTINCT source_id)'))
  end

  def consumers_evolution_per_endpoint_series(&)
    build_series(consumers_evolution_per_endpoint, &)
  end

  def consumers_cumulative_evolution_per_endpoint_series(&)
    build_cumulative_series(new_consumers_per_bucket_per_endpoint, &)
  end

  def multiple_endpoints?
    requested_controllers.nil? || requested_controllers.map { |controller| endpoint_title(controller) }.uniq.many?
  end

  def consumers_cumulative_evolution
    @consumers_cumulative_evolution ||= cumulate(new_consumers_per_bucket)
  end

  def new_consumers_per_bucket
    @new_consumers_per_bucket ||= scoped
      .group(:source_id)
      .select("source_id, #{date_trunc_sql} AS bucket")
      .order(Arel.sql("MIN(#{date_trunc_sql})"))
      .pluck(Arel.sql("MIN(#{date_trunc_sql})"))
      .tally
      .sort
      .map { |bucket, count| { bucket:, value: count } }
  end

  def new_consumers_per_bucket_per_endpoint # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
    @new_consumers_per_bucket_per_endpoint ||= scoped
      .group(:api, :source_id)
      .pluck(:api, :source_id, Arel.sql("MIN(#{date_trunc_sql})"))
      .map { |api, source_id, bucket| [endpoint_title(api), source_id, bucket] }
      .group_by { |endpoint, source_id, _| [endpoint, source_id] }
      .map { |(endpoint, _), rows| [endpoint, rows.min_by { |_, _, b| b }[2]] }
      .tally
      .sort_by(&:first)
      .map { |(endpoint, bucket), count| { endpoint:, bucket:, value: count } }
  end

  # card 554
  def consumers(page: 1, per: 10)
    Kaminari.paginate_array(consumers_rows).page(page).per(per)
  end

  def consumers_rows # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
    @consumers_rows ||= match_routes(
      ConsumptionSummary
        .where(date: filter.date_from..filter.date_to)
        .where(source_type: 'token')
        .joins(<<~SQL.squish)
          JOIN authorization_requests
            ON authorization_requests.external_id = #{ConsumptionSummary.table_name}.source_id
          JOIN user_authorization_request_roles
            ON user_authorization_request_roles.authorization_request_id = authorization_requests.id
            AND user_authorization_request_roles.role = 'demandeur'
          JOIN users ON users.id = user_authorization_request_roles.user_id
          LEFT JOIN organizations ON organizations.siret = authorization_requests.siret
        SQL
    )
      .group(
        'authorization_requests.external_id',
        'authorization_requests.public_id',
        'authorization_requests.siret',
        'authorization_requests.intitule',
        'users.email',
        'organizations.insee_payload'
      )
      .order(Arel.sql("COALESCE(SUM(#{ConsumptionSummary.table_name}.appels_totaux), 0) DESC"))
      .pluck(
        'authorization_requests.external_id',
        'authorization_requests.public_id',
        'authorization_requests.siret',
        'authorization_requests.intitule',
        'users.email',
        Arel.sql("organizations.insee_payload->'etablissement'->'uniteLegale'->>'denominationUniteLegale'"),
        Arel.sql("COALESCE(SUM(#{ConsumptionSummary.table_name}.appels_totaux), 0)"),
        Arel.sql("COALESCE(SUM(#{ConsumptionSummary.table_name}.appels_uniques), 0)")
      )
      .map do |row|
        {
          external_id: row[0],
          public_id: row[1],
          siret: row[2],
          intitule: row[3],
          email: row[4],
          denomination: row[5],
          total: row[6].to_i,
          unique: row[7].to_i
        }
      end
  end

  def habilitations_evolution # rubocop:disable Metrics/AbcSize
    @habilitations_evolution ||= AuthorizationRequest
      .where(api: filter_apis)
      .where(habilitation_scope_clause)
      .where(status: 'validated')
      .where(validated_at: filter.date_range)
      .group(habilitations_date_trunc_sql)
      .order(Arel.sql(habilitations_date_trunc_sql))
      .pluck(Arel.sql(habilitations_date_trunc_sql), Arel.sql('COUNT(*)'))
      .map { |bucket, value| { bucket:, value: value.to_i } }
  end

  def total_habilitations
    @total_habilitations ||= AuthorizationRequest
      .where(api: filter_apis)
      .where(habilitation_scope_clause)
      .where(status: filter.selected_statuses)
      .where(first_submitted_at: filter.date_range)
      .count
  end

  def habilitations_cumulative_evolution
    @habilitations_cumulative_evolution ||= cumulate(habilitations_evolution)
  end

  # card 547
  def habilitations(page: 1, per: 10)
    Kaminari.paginate_array(habilitations_rows).page(page).per(per)
  end

  def habilitations_rows # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
    @habilitations_rows ||= AuthorizationRequest
      .joins(<<~SQL.squish)
        LEFT JOIN user_authorization_request_roles
          ON user_authorization_request_roles.authorization_request_id = authorization_requests.id
          AND user_authorization_request_roles.role = 'demandeur'
        LEFT JOIN users ON users.id = user_authorization_request_roles.user_id
        LEFT JOIN organizations ON organizations.siret = authorization_requests.siret
      SQL
      .where(api: filter_apis)
      .where(habilitation_scope_clause)
      .where(status: filter.selected_statuses)
      .where(first_submitted_at: filter.date_range)
      .order(created_at: :desc)
      .pluck(
        :external_id,
        :public_id,
        :intitule,
        :siret,
        :status,
        :scopes,
        'users.email',
        Arel.sql("organizations.insee_payload->'etablissement'->'uniteLegale'->>'denominationUniteLegale'")
      )
      .map do |row|
        {
          external_id: row[0],
          public_id: row[1],
          intitule: row[2],
          siret: row[3],
          status: row[4],
          scopes: row[5],
          email: row[6],
          denomination: row[7]
        }
      end
  end

  private

  attr_reader :provider, :filter

  def all_provider? = provider.uid == 'all'

  MODALITIES = %w[civility ine france_connect nir].freeze # rubocop:disable Lint/UselessConstantScoping

  UNTITLED_ENDPOINT_SQL = Arel.sql("regexp_replace(api, '^.*/', '')") # rubocop:disable Lint/UselessConstantScoping

  ENDPOINT_METRIC_COLUMNS = { # rubocop:disable Lint/UselessConstantScoping
    total: 'appels_totaux',
    unique: 'appels_uniques',
    cached: 'appels_cache'
  }.freeze

  def scoped
    @scoped ||= match_routes(ConsumptionSummary.where(date: filter.date_from..filter.date_to))
  end

  def time_series(*sql_aggregates)
    scoped
      .group(date_trunc_sql)
      .order(Arel.sql(date_trunc_sql))
      .pluck(Arel.sql(date_trunc_sql), *sql_aggregates)
  end

  def per_api(*sql_aggregates)
    scoped.group(:api).pluck(:api, *sql_aggregates)
  end

  def success_per_controller
    @success_per_controller ||= per_api(*success_aggregates)
      .map { |controller, *counts| success_counts(*counts).merge(controller:) }
  end

  def success_aggregates
    [coalesce_sum(:appels_succes), coalesce_sum(:appels_echecs), coalesce_sum(:appels_erreurs_fournisseur)]
  end

  def success_counts(*counts)
    success, not_found, errors = counts.map(&:to_i)

    { success:, not_found:, errors:, total: success + not_found + errors }
  end

  def success_of(controller)
    success_per_controller.find { |row| row[:controller] == controller } || success_counts(0, 0, 0)
  end

  def modality_rank(row)
    MODALITIES.index(row[:modality]) || MODALITIES.size
  end

  def per_endpoint_time_series(aggregate_sql)
    scoped
      .group(endpoint_title_sql, date_trunc_sql)
      .order(Arel.sql(date_trunc_sql))
      .pluck(endpoint_title_sql, Arel.sql(date_trunc_sql), aggregate_sql)
      .map { |endpoint, bucket, value| { endpoint:, bucket:, value: value.to_i } }
  end

  def build_series(rows)
    buckets = rows.pluck(:bucket).uniq.sort

    rows.pluck(:endpoint).uniq.map do |endpoint|
      points = rows.select { |r| r[:endpoint] == endpoint }.index_by { |r| r[:bucket] }
      { label: endpoint, points: buckets.map { |b| [yield(b), points.dig(b, :value).to_i] } }
    end
  end

  def build_cumulative_series(rows, &)
    build_series(rows, &).each do |series|
      running = 0
      series[:points].map! { |label, value| [label, running += value] }
    end
  end

  def coalesce_sum(column)
    Arel::Nodes::NamedFunction.new('COALESCE', [ConsumptionSummary.arel_table[column].sum, Arel::Nodes.build_quoted(0)])
  end

  def match_routes(relation)
    return relation if requested_controllers.nil?

    relation.where(api: requested_controllers)
  end

  def requested_controllers
    @requested_controllers ||= compute_requested_controllers
  end

  def compute_requested_controllers
    return all_provider_controllers if all_provider?
    return nil if !filter.routes_submitted? && provider_controllers.empty?
    return provider_controllers unless filter.routes_submitted?

    expand_routes(filter.routes) & provider_controllers
  end

  def all_provider_controllers
    filter.routes_submitted? ? expand_routes(filter.routes) : provider_controllers
  end

  def expand_routes(routes)
    routes.flat_map { |r| filter.controllers_by_endpoint.fetch(r, [r]) }.uniq
  end

  def weighted_duration_sum_sql
    Arel.sql('COALESCE(SUM(avg_duration * (appels_succes + appels_echecs)), 0)')
  end

  def weighted_duration_weight_sql
    Arel.sql('COALESCE(SUM(appels_succes + appels_echecs), 0)')
  end

  def weighted_avg(row)
    sum, weight = Array(row).map(&:to_f)
    return 0.0 if weight.zero?

    sum / weight
  end

  def provider_controllers
    @provider_controllers ||= filter.controllers_by_endpoint.values.flatten.uniq
  end

  def date_trunc_sql
    "date_trunc('#{filter.pg_interval_unit}', date)"
  end

  def merge_rows(rows, key:, sum_keys:)
    rows.group_by { |r| r[key] }.map do |value, grouped|
      sum_keys.each_with_object({ key => value }) { |k, h| h[k] = grouped.sum { |r| r[k] } }
    end
  end

  def cumulate(series)
    running = 0
    series.map { |point| { bucket: point[:bucket], value: running += point[:value] } }
  end

  def habilitations_date_trunc_sql
    "date_trunc('#{filter.pg_interval_unit}', validated_at)"
  end

  def endpoint_title(api)
    endpoint_titles.fetch(api, api.to_s.split('/').last)
  end

  def endpoint_titles
    @endpoint_titles ||= build_endpoint_titles
  end

  def endpoint_title_sql
    @endpoint_title_sql ||= endpoint_titles.empty? ? UNTITLED_ENDPOINT_SQL : titled_endpoint_sql
  end

  def titled_endpoint_sql
    endpoint_titles
      .reduce(Arel::Nodes::Case.new(ConsumptionSummary.arel_table[:api])) { |titles, (controller, title)| titles.when(controller).then(title) }
      .else(UNTITLED_ENDPOINT_SQL)
  end

  def build_endpoint_titles
    filter.controllers_by_endpoint.each_with_object({}) do |(controller, all_controllers), map|
      title = filter.provider_endpoints.find { |e| e.controller == controller }&.title || controller
      all_controllers.each { |c| map[c] ||= title }
    end
  end

  def habilitation_scope_clause
    scopes = habilitation_scopes.presence
    return Arel.sql('1=0') if scopes.blank?

    array_literal = ActiveRecord::Base.sanitize_sql_array(['ARRAY[?]::text[]', scopes])
    Arel.sql("scopes ?| #{array_literal}")
  end

  def habilitation_scopes
    controllers = requested_controllers
    return provider.scopes if controllers.nil?
    return [] if controllers.empty?

    RouteScopesStore.scopes_for_controllers(controllers)
  end

  def filter_apis
    [filter.api.to_s]
  end
end
