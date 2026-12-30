class AccessLog < ApplicationRecord
  belongs_to :token, optional: true

  def readonly?
    %w[test development].none? { |env| Rails.env == env }
  end

  scope :since, ->(timestamp) { where('timestamp > ?', timestamp) }

  def self.with_statement_timeout(timeout)
    transaction do
      connection.execute("SET LOCAL statement_timeout = #{connection.quote(timeout)}")
      yield
    end
  end
end
