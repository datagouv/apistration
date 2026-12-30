RSpec.describe DailyCaps do
  let(:caps) { described_class.new }
  let(:config) { Rails.application.config_for(:daily_caps, env: 'production') }
  let(:uncapped_operation_ids) do
    %w[api_entreprise_v3_introspect api_particulier_v3_introspect api_particulier_v2_introspect]
  end
  let(:authenticated_operation_ids) do
    OperationIdResolver.mapping.keys.grep(/\Aapi_(entreprise|particulier)_v[23]_/) - uncapped_operation_ids
  end
  let(:tiered_operation_ids) { config[:tiers].values.flat_map { |tier| tier[:endpoints] } }

  it 'gives a daily cap to every authenticated data endpoint, introspection aside' do
    uncapped = authenticated_operation_ids - caps.operation_ids

    expect(uncapped).to be_empty, "endpoints without a tier in daily_caps.yml: #{uncapped.join(', ')}"
  end

  it 'names only endpoints that exist' do
    unknown = caps.operation_ids - OperationIdResolver.mapping.keys

    expect(unknown).to be_empty, "unknown operation ids in daily_caps.yml: #{unknown.join(', ')}"
  end

  it 'puts each endpoint in a single tier' do
    duplicated = tiered_operation_ids.tally.select { |_, count| count > 1 }.keys

    expect(duplicated).to be_empty, "endpoints in several tiers of daily_caps.yml: #{duplicated.join(', ')}"
  end

  it 'gives every tier and every API total a positive whole limit in production' do
    limits = config[:tiers].values.pluck(:limit) + config[:totals].values

    expect(limits).to all(be_a(Integer).and(be_positive))
    expect(config[:totals].keys).to contain_exactly(:api_entreprise, :api_particulier)
  end
end
