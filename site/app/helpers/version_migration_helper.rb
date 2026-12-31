module VersionMigrationHelper
  FOLDED_FROM = 10
  URL_CHARACTER = /[^[:space:]<>"«»()]/
  BRACKETED = /\(#{URL_CHARACTER}*\)/
  TYPED_URL = %r{(https?://(?:#{BRACKETED}|#{URL_CHARACTER})*(?:#{BRACKETED}|[^[:space:]<>"«»().,;:!?'’\]]))}

  def typed_text_to_html(text)
    simple_format(safe_join(text.split(TYPED_URL).map { |part| part.match?(/\A#{TYPED_URL}\z/o) ? link_to(part, part) : part }))
  end

  def foldable_table(rows, more:, labelledby:, head:, &row)
    shown, folded = rows.partition.with_index { |_, index| index < FOLDED_FROM }

    render('admin/version_migrations/foldable_table', shown:, folded:, more:, labelledby:, head:, row:)
  end

  def version_calls(calls)
    calls.sort_by(&:first).reverse.map { |label, total| "#{label}\u00A0:\u00A0#{number_with_delimiter(total)}" }.join(', ')
  end
end
