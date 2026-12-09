class BCN::Nomenclature
  def initialize(table_name)
    @table = BCN::Table.new(table_name)
  end

  def libelle(code)
    libelles[code]
  end

  private

  def libelles
    AppConfig.fetch("bcn:#{@table.name}") do
      @table.libelles.freeze
    end
  end
end
