# frozen_string_literal: true

RSpec.describe 'OpenAPI nullable objects', type: :acceptance do
  let(:definition_paths) do
    %w[
      swagger/openapi-entreprise.yaml
      swagger/openapi-particulier.yaml
    ]
  end

  let(:declared_exceptions) do
    [
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1token~1introspect/get/responses/200/content/application~1json/schema/properties/data/properties/delegation',
      'swagger/openapi-particulier.yaml#/paths/~1v3~1token~1introspect/get/responses/200/content/application~1json/schema/properties/data/properties/delegation',
      'swagger/openapi-particulier.yaml#/paths/~1v5~1men~1scolarites~1identite/get/responses/200/content/application~1json/schema/properties/data/properties/regime_pensionnat',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1fondations~1{siren_or_siret_or_rnf}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/cloture_exercice',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1data_subvention~1associations~1{siren_or_siret_or_rna}~1subventions/get/responses/200/content/application~1json/schema/properties/data/items/properties/data/properties/demande_subvention',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1fondations~1{siren_or_siret_or_rnf}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/service_instructeur',
      'swagger/openapi-entreprise.yaml#/paths/~1v4~1qualibat~1etablissements~1{siret}~1certification_batiment/get/responses/200/content/application~1json/schema/properties/data/properties/entity/properties/certifications/items',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/service_instructeur',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/cloture_exercice',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/dirigeants/items/properties/personne_morale',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/groupement',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1open_data~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/service_instructeur',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1open_data~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/identite/properties/cloture_exercice',
      'swagger/openapi-entreprise.yaml#/paths/~1v3~1ministere_interieur~1siaf~1associations~1open_data~1{siren_or_siret_or_rna}/get/responses/200/content/application~1json/schema/properties/data/properties/groupement'
    ]
  end

  def nullable_objects_in(definition_path)
    nullable_objects_below(YAML.load_file(definition_path), []).map { |pointer| "#{definition_path}##{pointer}" }
  end

  def nullable_objects_below(node, location)
    case node
    when Hash
      own = node['type'] == 'object' && node['nullable'] == true ? [json_pointer(location)] : []
      own + node.flat_map { |key, child| nullable_objects_below(child, location + [key.to_s]) }
    when Array
      node.each_with_index.flat_map { |child, index| nullable_objects_below(child, location + [index.to_s]) }
    else
      []
    end
  end

  def json_pointer(location)
    location.map { |segment| "/#{segment.gsub('~', '~0').gsub('/', '~1')}" }.join
  end

  it 'declares no nullable object outside the exceptions of design rule 4' do
    undeclared = definition_paths.flat_map { |definition_path| nullable_objects_in(definition_path) } - declared_exceptions

    expect(undeclared).to be_empty, <<~MESSAGE
      An object is never nullable (docs/development/regles_de_conception.md, rule 4):
      return every key with null leaves instead. Nullable objects found:
      #{undeclared.join("\n")}
    MESSAGE
  end

  it 'lists only exceptions still present in the swagger' do
    found = definition_paths.flat_map { |definition_path| nullable_objects_in(definition_path) }

    expect(declared_exceptions - found).to be_empty
  end
end
