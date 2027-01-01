module TelexEntriesHelper
  TELEX_CRITICALITY_BADGES = { 'critical' => 'error', 'notable' => 'info' }.freeze
  TELEX_BOOLEANS = { true => 'oui', false => 'non' }.freeze
  TELEX_TIME_KEY = /_at\z/
  TELEX_TARGET_PATHS = {
    'user' => :edit_admin_user_path,
    'editor' => :admin_editor_path,
    'authorization_request' => :admin_authorization_request_path
  }.freeze

  def telex_event_label(event_name)
    t("telex_entries.events.#{event_name.tr('.', '_')}", default: event_name)
  end

  def telex_criticality_badge(entry)
    return if entry.criticality.nil?

    telex_badge(t("telex_entries.criticalities.#{entry.criticality}"), TELEX_CRITICALITY_BADGES[entry.criticality])
  end

  def telex_denied_badge(entry)
    telex_badge(t('telex_entries.denied'), 'warning') if entry.denied?
  end

  def telex_target(entry)
    type, id = entry.target.values_at('type', 'id')
    path = TELEX_TARGET_PATHS[type]
    name = telex_target_name(entry.target).presence || (id if path)
    label = [t("telex_entries.targets.#{type}", default: type), name].compact.join(' : ')
    return link_to(label, public_send(path, id)) if path && id

    safe_join([label, (tag.div(id, class: 'fr-text--xs fr-mb-0') if id)].compact)
  end

  def telex_details(entry)
    rows = TelexEntry::Details.new(entry.details).rows.map { |row| tag.div(telex_detail(row), class: 'fr-text--sm fr-mb-0') }

    rows.any? ? safe_join(rows) : '—'
  end

  private

  def telex_target_name(target)
    datapass_id = target['datapass_id']

    [*target.values_at('email', 'name', 'editor_name'), ("DataPass ##{datapass_id}" if datapass_id)].compact.join(', ')
  end

  def telex_detail(row)
    values = row.change? ? [row.previous_value, row.value] : [row.value]

    "#{t("telex_entries.details.#{row.key}", default: row.key)} : #{values.map { |value| telex_value(row.key, value) }.join(' → ')}"
  end

  def telex_value(key, value)
    return Time.zone.parse(value).strftime('%d/%m/%Y à %Hh%M') if value && TELEX_TIME_KEY.match?(key)

    TELEX_BOOLEANS.fetch(value) { format_admin_activity_value(value.presence) }
  end

  def telex_badge(label, variant)
    tag.p(label, class: ['fr-badge', 'fr-badge--sm', 'fr-badge--no-icon', ("fr-badge--#{variant}" if variant)])
  end
end
