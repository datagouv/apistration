FactoryBot.define do
  factory :telex_entry do
    event_name { 'token.api_token.revealed' }
    author_role { 'user' }
    sequence(:author_email) { |n| "auteur#{n}@example.com" }
    namespace { 'entreprise' }
    target { { type: 'token', id: SecureRandom.uuid, datapass_id: '1234' } }
    details { { surface: 'user' } }
  end
end
