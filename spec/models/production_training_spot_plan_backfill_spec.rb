# frozen_string_literal: true

require 'rails_helper'
require Rails.root.join('db/migrate/20261203120300_backfill_plans_for_production_course_titles')

describe BackfillPlansForProductionCourseTitles do
  let(:platform) { create(:platform, name: 'Parkour Paris', domain: 'parkourparis.fr') }
  let(:category) { create(:category, platform:) }

  before { %w[Bercy Austerlitz Olympiades].each { |name| create(:training_spot, platform:, name:) } }

  it 'creates the published plans for production titles and preserves an existing assignment' do
    mixed = create(:course, category:, weekday: :lundi, title: 'Lundi Adultes Mixte 19h00 - 20h30')
    women = create(:course, category:, weekday: :lundi, title: 'Lundi Adultes Féminin 19h00 - 20h30')
    ados = create(:course, category:, weekday: :samedi, title: 'Samedi Ados B (13 - 15 ans) 16h00 - 17h15')
    kidz = create(:course, category:, weekday: :samedi, title: 'Samedi Kidz (6-7 ans) 11h - 12h')
    health = create(:course, category:, weekday: :samedi, title: 'Samedi Adultes (Parkour Santé) 9h30 - 10h45')
    manual = create(:training_spot_plan, platform:, courses: [health], starts_on: Date.new(2027, 4, 19), ends_on: Date.new(2027, 6, 27),
                                         ordered_spot_ids: [platform.training_spots.find_by!(name: 'Olympiades').id])

    migration = described_class.new
    expect { migration.up }.to change(TrainingSpotPlan, :count).by(12)
    expect { migration.up }.not_to change(TrainingSpotPlan, :count)

    expect(spot(mixed, '2026-11-09')).to eq('Austerlitz')
    expect(spot(women, '2026-11-09')).to eq('Olympiades')
    expect(spot(mixed, '2027-01-04')).to be_nil
    expect(spot(ados, '2026-12-19')).to eq('Austerlitz')
    expect(spot(kidz, '2027-04-24')).to eq('Bercy')
    expect(TrainingSpotPlan.covering(Date.new(2027, 4, 24)).joins(:courses).where(courses: { id: health.id })).to eq([manual])
    expect(spot(health, '2027-04-24')).to eq('Olympiades')
  end

  def spot(course, date)
    TrainingSpotPlan.spot_for(course:, date: Date.iso8601(date))&.name
  end
end
