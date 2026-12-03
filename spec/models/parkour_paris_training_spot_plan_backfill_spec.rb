# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/migrate/20261203120200_backfill_parkour_paris_training_spot_plans')

describe BackfillParkourParisTrainingSpotPlans do
  let(:platform) { create(:platform, name: 'Parkour Paris', domain: 'parkourparis.fr') }
  let(:category) { create(:category, platform:) }

  before do
    %w[Bercy Austerlitz Olympiades].each { |name| create(:training_spot, platform:, name:) }
  end

  def spot(course, date)
    TrainingSpotPlan.spot_for(course:, date: Date.iso8601(date))&.name
  end

  it 'imports published periods once and preserves existing plans' do
    adults = create(:course, category:, weekday: :mercredi, title: 'Parkour Adults - Wednesday (19h00 - 20h30)')
    women = create(:course, category:, weekday: :lundi, title: 'Parkour Féminin - Lundi (19h00 - 20h30)')
    ados = create(:course, category:, weekday: :mercredi, title: 'Parkour Ados - Mercredi (14h15 - 15h30)')
    create(:training_spot_plan, platform:, courses: [women], starts_on: Date.new(2026, 11, 2),
                                ordered_spot_ids: [platform.training_spots.find_by!(name: 'Bercy').id])

    migration = described_class.new
    expect { migration.up }.to change(TrainingSpotPlan, :count).by(6)
    expect { migration.up }.not_to change(TrainingSpotPlan, :count)

    expect(spot(adults, '2026-11-11')).to eq('Austerlitz')
    expect(spot(adults, '2027-01-06')).to be_nil
    expect(spot(women, '2026-11-09')).to eq('Bercy')
    expect(spot(ados, '2026-10-21')).to be_nil
    expect(spot(ados, '2027-04-21')).to eq('Bercy')
  end
end
