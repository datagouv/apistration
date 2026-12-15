class OpenAPISchemaToExample
  attr_reader :schema

  def initialize(schema)
    @schema = schema
  end

  # rubocop:disable-next Metrics/CyclomaticComplexity, Metrics/AbcSize, Metrics/MethodLength
  def perform
    case schema['type']
    when 'array'
      schema['example'].presence || [
        self.class.new(schema['items']).perform
      ].flatten
    when 'object'
      schema['properties'].to_h.transform_values do |value|
        self.class.new(value).perform
      end
    when 'string'
      default = schema['format'] == 'date' ? Time.zone.today.to_s : 'lorem'
      extract_value(schema, default)
    when 'integer', 'number'
      extract_value(schema, rand(50))
    when 'boolean'
      extract_value(schema, true)
    when 'date'
      extract_value(schema, Time.zone.today.to_s)
    else
      'ipsum'
    end
  end

  private

  def extract_value(sub_schema, default)
    sub_schema.fetch('example', default)
  end
end
