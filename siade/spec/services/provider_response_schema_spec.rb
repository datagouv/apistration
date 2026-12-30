require 'rails_helper'

RSpec.describe ProviderResponseSchema do
  def self.declared_schemas
    interactors = Rails.root.join('app/interactors')

    interactors.glob('**/validate_response.rb').filter_map { |file|
      file.relative_path_from(interactors).to_s.delete_suffix('.rb').camelize.constantize.response_schema
    }.uniq
  end

  def recorded_bodies(cassettes)
    Rails.root.glob("spec/fixtures/cassettes/#{cassettes}")
      .flat_map { |file| YAML.unsafe_load_file(file)['http_interactions'] }
      .select { |interaction| sirene_etablissement?(interaction) }
      .map { |interaction| JSON.parse(uncompressed(interaction['response']['body']['string'])) }
      .flat_map { |body| one_body_per_etablissement(body) }
  end

  def one_body_per_etablissement(body)
    return [body] unless body.key?('etablissements')

    body['etablissements'].map { |etablissement| body.merge('etablissements' => [etablissement]) }
  end

  def sirene_etablissement?(interaction)
    interaction['response']['status']['code'] == 200 && interaction['request']['uri'].include?('/siret')
  end

  def uncompressed(body)
    body.b.start_with?("\x1F\x8B".b) ? ActiveSupport::Gzip.decompress(body) : body
  end

  def payloads(glob)
    Rails.root.glob("spec/fixtures/payloads/#{glob}").map { |file| JSON.parse(file.read) }
  end

  let(:valid_responses) do
    {
      'insee/etablissement' => recorded_bodies('insee/{siret,siege}/*.yml') + payloads('insee/partially_diffusible_etablissement_*.json'),
      'cnav/quotient_familial_v2' => payloads('cnav/quotient_familial_v2/make_request_valid*.json')
    }
  end

  it 'has one file per declared schema, and no unused file' do
    files = described_class::ROOT.glob('**/*.json').map { |file| file.relative_path_from(described_class::ROOT).to_s.delete_suffix('.json') }

    expect(files).to match_array(self.class.declared_schemas)
  end

  declared_schemas.each do |name|
    describe name do
      it 'is a valid JSON Schema' do
        schema = JSON.parse(described_class::ROOT.join("#{name}.json").read)

        expect(JSONSchemer.validate_schema(schema).to_a).to be_empty
      end

      it 'accepts the valid responses of the provider we recorded' do
        bodies = valid_responses.fetch(name)

        expect(bodies).not_to be_empty
        expect(bodies.flat_map { |body| described_class.new(name).violations(body) }).to be_empty
      end
    end
  end
end
