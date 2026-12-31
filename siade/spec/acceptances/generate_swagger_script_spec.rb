require 'open3'

RSpec.describe 'bin/generate_swagger.sh' do
  include FakeExecutablesHelper

  subject(:generation) do
    run_with_fake_executables('bin/generate_swagger.sh', 'bundle' => <<~BASH)
      echo "ran $*"
      [[ "$*" != *"#{failing_step}"* ]]
    BASH
  end

  let(:output) { generation.first }
  let(:status) { generation.last }

  context 'when every step succeeds' do
    let(:failing_step) { 'no such step' }

    it 'succeeds' do
      expect(status).to be_success
    end
  end

  {
    'rails rswag' => 'rswag',
    'augment_openapi_files.rb' => 'augment_openapi_files',
    'generate_errors_nomenclature.rb' => 'generate_errors_nomenclature'
  }.each do |command, step|
    context "when #{step} fails" do
      let(:failing_step) { command }

      it 'fails and names the step' do
        expect(status).not_to be_success
        expect(output).to include("Swagger generation failed (#{step})")
      end

      it 'still runs the other steps, so that a failing example does not leave half-written files' do
        expect(output.scan(/^ran /).size).to eq(3)
      end
    end
  end
end
