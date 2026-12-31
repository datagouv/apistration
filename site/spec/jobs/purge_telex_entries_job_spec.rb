require 'rails_helper'

RSpec.describe PurgeTelexEntriesJob do
  it 'deletes the actions older than 90 days and keeps the others' do
    create(:telex_entry, created_at: 90.days.ago - 1.day)
    kept = create(:telex_entry, created_at: 90.days.ago + 1.day)

    described_class.perform_now

    expect(TelexEntry.all).to contain_exactly(kept)
  end
end
