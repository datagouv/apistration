require 'kramdown'

class NewTabSafeHtmlConverter < Kramdown::Converter::Html
  DSFR_TABLE_OPTIONS = %w[class caption row-headers].freeze

  def convert_a(element, indent)
    protect_window_opener(element)
    super
  end

  def convert_html_element(element, indent)
    protect_window_opener(element) if element.value == 'a'
    super
  end

  def convert_table(element, indent)
    return super unless dsfr_table?(element)

    options = element.attr.dup
    element.attr.except!(*DSFR_TABLE_OPTIONS)
    element.options[:dsfr] = { row_headers: options['row-headers'] == 'true' }
    table = with_caption(super, options['caption'])
    element.attr.replace(options)

    dsfr_table_block(options['class'], table)
  end

  def convert_td(element, indent)
    table, section, row = @stack.last(3)
    return super unless table.options[:dsfr]

    if section.type == :thead
      element.children.empty? ? dsfr_cell(:td, nil, element, indent) : dsfr_cell(:th, 'col', element, indent)
    elsif table.options[:dsfr][:row_headers] && row.children.first.equal?(element)
      dsfr_cell(:th, 'row', element, indent)
    else
      super
    end
  end

  private

  def dsfr_cell(name, scope, element, indent)
    table, _section, row = @stack.last(3)
    attributes = element.attr.merge('scope' => scope).compact
    alignment = table.options[:alignment][row.children.index(element)]
    attributes['style'] = "text-align: #{alignment}" unless alignment == :default
    format_as_block_html(name, attributes, inner(element, indent), indent)
  end

  def dsfr_table_block(classes, table)
    <<~HTML
      <div class="#{escape_html(classes, :attribute)} fr-table--bordered fr-table--multiline">
        <div class="fr-table__wrapper">
          <div class="fr-table__container">
            <div class="fr-table__content">
              #{table}
            </div>
          </div>
        </div>
      </div>
    HTML
  end

  def dsfr_table?(element)
    element.attr['class'].to_s.split.include?('fr-table')
  end

  def with_caption(table, caption)
    return table unless caption

    table.sub(/<table[^>]*>/) { |tag| "#{tag}\n<caption>#{escape_html(caption)}</caption>" }
  end

  def protect_window_opener(element)
    return unless element.attr['target'] == '_blank'

    element.attr['rel'] = 'noopener noreferrer'
    element.children << new_window_label
  end

  def new_window_label
    label = Kramdown::Element.new(:html_element, 'span', { 'class' => 'fr-sr-only' }, category: :span)
    label.children << Kramdown::Element.new(:text, '(nouvelle fenêtre)')
    label
  end
end
