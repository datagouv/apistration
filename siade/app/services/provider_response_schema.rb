class ProviderResponseSchema
  ROOT = Rails.root.join('config/provider_response_schemas')

  MAX_VIOLATIONS = 10

  UNKNOWN_FIELD = 'unknown_field'.freeze
  UNKNOWN_FIELD_POINTER = %r{/additionalProperties\z}
  ARRAY_INDEX = /\A\d+\z/
  FIELD_NAME = /\A[a-z][a-zA-Z0-9_]{0,79}\z/

  Violation = Data.define(:path, :rule)

  def initialize(name)
    @name = name
  end

  def violations(payload)
    all_violations = schemer.validate(payload).flat_map { |error| violations_of(error) }.uniq

    all_violations.partition { |violation| violation.rule != UNKNOWN_FIELD }.flatten(1).first(MAX_VIOLATIONS)
  end

  private

  def schemer
    AppConfig.fetch("provider_response_schema:#{@name}") do
      JSONSchemer.schema(JSON.parse(ROOT.join("#{@name}.json").read), regexp_resolver: 'ecma')
    end
  end

  def violations_of(error)
    segments = error['data_pointer'].split('/', -1).drop(1)

    return missing_fields(segments, error['details']['missing_keys']) if error['type'] == 'required'

    [Violation.new(path: path(segments), rule: rule(error))]
  end

  def missing_fields(segments, keys)
    keys.map { |key| Violation.new(path: path([*segments, key]), rule: 'required') }
  end

  def rule(error)
    return UNKNOWN_FIELD if error['schema_pointer'].match?(UNKNOWN_FIELD_POINTER)

    error['type'] == error.dig('schema', 'type') ? 'type' : error['type']
  end

  def path(segments)
    "/#{segments.map { |segment| payload_free(segment) }.join('/')}"
  end

  def payload_free(segment)
    return '*' if segment.match?(ARRAY_INDEX)

    declared_fields.include?(segment) || segment.match?(FIELD_NAME) ? segment : '?'
  end

  def declared_fields
    schema = schemer.value

    AppConfig.fetch("provider_response_schema_fields:#{@name}") { field_names(schema).to_set }
  end

  def field_names(node)
    case node
    in Hash then [*node['properties'].try(:keys), *node['required'], *field_names(node.values)]
    in Array then node.flat_map { |child| field_names(child) }
    else []
    end
  end
end
