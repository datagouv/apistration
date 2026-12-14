module TableHelper
  def table_head(*headers)
    tag.thead do
      tag.tr { safe_join(headers.map { |header| tag.th(header, scope: 'col') }) }
    end
  end
end
