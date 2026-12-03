# frozen_string_literal: true

FactoryBot.define do
  factory :training_spot do
    platform { association(:platform) }
    sequence(:name) { |number| "Spot #{number}" }
  end

  factory :training_spot_plan do
    platform { association(:platform) }
    sequence(:name) { |number| "Plan #{number}" }
    starts_on { Date.new(2026, 11, 2) }
    ends_on { Date.new(2026, 12, 20) }
    courses { [create(:course, category: create(:category, platform:, title: "Category #{SecureRandom.hex(4)}"))] }
    ordered_spot_ids { [create(:training_spot, platform:).id] }
  end
end
