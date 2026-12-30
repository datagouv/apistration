FactoryBot.define do
  factory :calling_ip do
    authorization_request
    day { Date.yesterday }
    ip { '192.0.2.10' }
    calls_count { 10 }
    country_code { 'FR' }
  end
end
