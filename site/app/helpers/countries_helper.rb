module CountriesHelper
  def country_name(code)
    t("countries.#{code}", default: code)
  end
end
