class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  def self.within_statement_timeout(timeout)
    with_connection do |connection|
      connection.transaction do
        connection.execute("SET LOCAL statement_timeout = '#{timeout}'")
        yield
      end
    end
  end

  def readonly?
    !Rails.env.local?
  end
end
