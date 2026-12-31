class SecurityReview::EditorDirectory
  def initialize(namespace)
    @namespace = namespace
    @editors_by_ip = {}
  end

  def for_demarche(demarche)
    by_demarche[demarche]
  end

  def for_ip(ip_address)
    @editors_by_ip[ip_address] ||= editors_covering(AllowedIpsValidator.parse(ip_address))
  end

  private

  def editors
    @editors ||= Editor.for_api(@namespace).includes(:use_cases).order(:name).to_a
  end

  def by_demarche
    @by_demarche ||= editors.each_with_object({}) do |editor, index|
      editor.use_cases.filter_map(&:form_uid).each { |form_uid| index[form_uid] = editor }
    end
  end

  def editors_covering(address)
    return [] unless address&.ipv4?

    ranges.select { |_editor, editor_ranges| editor_ranges.any? { |range| range.cover?(address.to_i) } }.map(&:first)
  end

  def ranges
    @ranges ||= editors.map do |editor|
      [editor, editor.allowed_ips.filter_map { |entry| AllowedIpsValidator.parse(entry) }.select(&:ipv4?).map { |entry| numeric_range(entry) }]
    end
  end

  def numeric_range(entry)
    addresses = entry.to_range

    addresses.begin.to_i..addresses.end.to_i
  end
end
