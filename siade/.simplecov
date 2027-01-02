SimpleCov.profiles.define 'siade' do
  load_profile 'rails'

  skip 'vendor'
  skip 'lib/siade'
  skip 'app/controllers/api_entreprise/v2'
  skip 'app/serializers/api_entreprise/certificat_rge_ademe_serializer.rb'
  skip 'app/serializers/api_entreprise/bilans_entreprise_bdf_serializer.rb'
  skip do |source_file|
    File.basename(source_file.filename).include?('v2')
  end

  if ENV['CI']
    require 'simplecov-cobertura'

    SimpleCov.formatters = [
      SimpleCov::Formatter::HTMLFormatter,
      SimpleCov::Formatter::CoberturaFormatter
    ]
  end
end
