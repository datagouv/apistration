module VersionMigrationHelper
  FOLDED_FROM = 10

  def foldable_table(rows, more:, labelledby:, head:, &row)
    shown, folded = rows.partition.with_index { |_, index| index < FOLDED_FROM }

    render('admin/version_migrations/foldable_table', shown:, folded:, more:, labelledby:, head:, row:)
  end
end
