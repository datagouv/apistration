FactoryBot.define do
  factory :daily_cap_exception do
    authorization_request
    scope { 'api_entreprise_total' }
    daily_limit { 10_000 }
    starts_on { Date.current }
    ends_on { 1.month.from_now.to_date }
    reason { 'campagne_nationale' }
  end
end
