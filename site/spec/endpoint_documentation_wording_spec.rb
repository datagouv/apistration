require 'rails_helper'

RSpec.describe 'Endpoint documentation wording' do # rubocop:disable RSpec/DescribeClass
  let(:card_description_max_length) { 200 }

  let(:forbidden_wordings) do
    {
      /[Rr]épertoire\s+National/ => 'long names of registries are lowercase, short name in parentheses: « répertoire national des associations (RNA) »',
      /(?<=[[:alpha:],] )Ministère/ => 'ministries are lowercase inside a sentence: « le ministère de l\'Intérieur »',
      /scopes?\s+(du|de\s+votre)\s+jeton/i => 'say « droits de l\'habilitation », users never see scopes'
    }
  end

  let(:endpoints) { APIEntreprise::Endpoint.all + APIParticulier::Endpoint.all + APIParticulier::EndpointV2.all }

  def prose(node)
    case node
    when Hash then node.except('example', 'enum', 'default').flat_map { |key, value| prose(key == 'examples' ? example_texts(value) : value) }
    when Array then node.flat_map { |value| prose(value) }
    when String then [readable(node)]
    else []
    end
  end

  def example_texts(examples)
    Hash.try_convert(examples).to_h.values.map { |example| Hash.try_convert(example).to_h.except('value') }
  end

  def readable(text)
    text.gsub(/`[^`]*`/, '').delete('*').gsub(/\s+/, ' ')
  end

  def fiche(endpoint)
    "#{endpoint.class.name.split('::').first}::EndpointsStore".constantize.find(endpoint.uid)
  end

  it 'keeps the catalogue card description within 200 characters' do
    too_long = endpoints.select { |endpoint| endpoint.description.to_s.length > card_description_max_length }
      .map { |endpoint| "#{endpoint.uid} (#{endpoint.description.length} characters)" }

    expect(too_long).to be_empty,
      "Card descriptions over #{card_description_max_length} characters (description of the operation in commons/endpoints/_swagger_shared, without listing the data):\n#{too_long.map { |line| "  #{line}" }.join("\n")}"
  end

  it 'follows the wording rules in the fiche and the OpenAPI definition' do
    offenses = endpoints.uniq(&:uid).flat_map do |endpoint|
      texts = prose(fiche(endpoint)) + prose(endpoint.open_api_definition)

      forbidden_wordings.flat_map do |pattern, rule|
        texts.filter_map do |text|
          match = text.match(pattern)
          "#{endpoint.uid}: « …#{match.pre_match.last(30)}#{match[0]} » — #{rule}" if match
        end
      end
    end

    expect(offenses.uniq).to be_empty,
      "Wording rules broken (see .claude/skills/edit-endpoint):\n#{offenses.uniq.map { |line| "  #{line}" }.join("\n")}"
  end
end
