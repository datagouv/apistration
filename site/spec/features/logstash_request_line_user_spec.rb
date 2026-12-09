RSpec.describe 'User on the logstash request line', app: :api_entreprise do
  let(:user) { create(:user, editor: create(:editor, name: 'Acme Logiciels', siret: '12345678901234')) }
  let(:logstash_output) { StringIO.new }
  let(:request_line) { JSON.parse(logstash_output.string.lines.last) }

  before do
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
    login_as(user)
  end

  it 'names the signed-in user, their role and their editor on every request line, to tie each request to a person' do
    visit authorization_requests_path

    expect(request_line).to include('tags' => ['request'], 'user' => { 'email' => user.email, 'role' => 'editor', 'editor_name' => 'Acme Logiciels', 'editor_siret' => '12345678901234' })
  end
end
