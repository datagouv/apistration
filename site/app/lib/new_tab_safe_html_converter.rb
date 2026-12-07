require 'kramdown'

class NewTabSafeHtmlConverter < Kramdown::Converter::Html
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

    classes = element.attr.delete('class')
    caption = element.attr.delete('caption')
    table = with_caption(super, caption)
    element.attr['class'] = classes
    element.attr['caption'] = caption if caption

    dsfr_table_block(classes, table)
  end

  private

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
