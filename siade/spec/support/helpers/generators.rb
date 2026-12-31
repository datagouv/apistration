RSpec.shared_context 'with generator' do
  destination Rails.root.join("tmp/generators/#{Process.pid}").to_s

  before { prepare_destination }

  after { FileUtils.rm_rf(destination_root) }
end
