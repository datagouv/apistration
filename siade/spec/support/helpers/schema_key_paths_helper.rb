module SchemaKeyPathsHelper
  def key_paths(value, prefix = nil)
    case value
    when Hash
      value.flat_map { |key, child| [[prefix, key].compact.join('.')] + key_paths(child, [prefix, key].compact.join('.')) }
    when Array
      value.flat_map { |item| key_paths(item, "#{prefix}[]") }.uniq
    else
      []
    end
  end

  def documented_key_paths(properties, prefix = nil)
    properties.flat_map do |key, schema|
      path = [prefix, key].compact.join('.')
      children = schema['properties'] || schema.dig('items', 'properties')
      nested_prefix = schema['items'] ? "#{path}[]" : path

      [path] + (children ? documented_key_paths(children, nested_prefix) : [])
    end
  end
end
