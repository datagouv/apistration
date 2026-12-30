RSpec.describe ActiveSupport::ParameterFilter do
  subject(:logged) { described_class.new(Rails.application.config.filter_parameters).filter(params) }

  let(:params) { { 'follow_up' => { 'needs_follow_up' => '1', 'follow_up_note' => 'IP partagée' } } }

  it 'keeps the internal follow-up note of a habilitation out of the logs' do
    expect(logged).to eq('follow_up' => { 'needs_follow_up' => '1', 'follow_up_note' => '[FILTERED]' })
  end
end
