require 'csv'

class BCN::Table
  class Unknown < StandardError; end

  DIRECTORY = Rails.root.join('config/data/bcn')
  REGISTRY_PATH = DIRECTORY.join('tables.yml')

  attr_reader :name

  def self.registry
    AppConfig.yaml_file(REGISTRY_PATH)
  end

  def self.source_folder_id
    registry.fetch('source_folder_id')
  end

  def initialize(name, directory: DIRECTORY)
    @name = name.to_s
    @directory = Pathname(directory)
    @config = self.class.registry.fetch('tables').fetch(@name) do
      raise Unknown, "BCN table #{@name} is not declared in #{REGISTRY_PATH}"
    end
  end

  def code_column
    @config.fetch('code')
  end

  def libelle_columns
    @config.fetch('libelle')
  end

  def ambiguous_codes
    @config.fetch('ambiguous_codes', [])
  end

  def source_filename
    "#{name}.csv"
  end

  def path
    @directory.join(source_filename)
  end

  def libelles
    CSV.foreach(path, headers: true).to_h { |row| [row['code'], row['libelle']] }
  end
end
