require 'rails_helper'

RSpec.describe 'POST /auth/api_gouv_*' do
  %w[entreprise particulier].each do |type|
    context "when on API #{type.capitalize}" do
      before { host! "#{type}.api.localtest.me" }

      it 'is an unknown page, not a server error' do
        expect { post "/auth/api_gouv_#{type}" }.to raise_error(ActionController::RoutingError)
      end
    end
  end
end
