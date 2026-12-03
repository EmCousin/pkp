# frozen_string_literal: true

require 'rails_helper'

describe TrainingSpotPlan do
  let(:platform) { create(:platform) }
  let(:category) { create(:category, platform:) }
  let(:bercy) { create(:training_spot, platform:, name: 'Bercy') }
  let(:austerlitz) { create(:training_spot, platform:, name: 'Austerlitz') }
  let(:olympiades) { create(:training_spot, platform:, name: 'Olympiades') }
  let(:monday_course) { create(:course, category:, weekday: :lundi) }
  let(:wednesday_course) { create(:course, category:, weekday: :mercredi) }
  let(:womens_course) { create(:course, category:, weekday: :mardi) }
  let(:monday) { Date.new(2026, 11, 2) }

  def plan_for(courses, spots, **attributes)
    create(:training_spot_plan, platform:, courses:, ordered_spot_ids: spots.map(&:id),
                                starts_on: monday, ends_on: Date.new(2026, 12, 20), **attributes)
  end

  describe '.spot_for' do
    before do
      plan_for([monday_course, wednesday_course], [bercy, austerlitz, olympiades], name: 'Adultes mixte')
      plan_for([womens_course], [austerlitz, olympiades, bercy], name: 'Adultes femmes')
    end

    def spot(course, date) = described_class.spot_for(course:, date:)

    it 'rotates through the spots in 7-day steps and wraps around' do
      expected = %w[Bercy Austerlitz Olympiades Bercy Austerlitz Olympiades Bercy]
      dates = (0..6).map { |week| monday + (week * 7) }

      expect(dates.map { |date| spot(monday_course, date).name }).to eq(expected)
    end

    it 'gives every weekday of a week and every course of the shared plan the same spot' do
      week = monday + 7

      expect(spot(monday_course, week).name).to eq('Austerlitz')
      expect(spot(wednesday_course, week + 2).name).to eq('Austerlitz')
      expect(spot(monday_course, week + 6).name).to eq('Austerlitz')
    end

    it 'uses the separate order of an independent plan' do
      expect((0..2).map { |week| spot(womens_course, monday + (week * 7)).name })
        .to eq(%w[Austerlitz Olympiades Bercy])
    end

    it 'returns the last published week through the end date and nothing afterwards' do
      expect(spot(monday_course, Date.new(2026, 12, 20)).name).to eq('Bercy')
      expect(spot(monday_course, Date.new(2026, 12, 21))).to be_nil
    end

    it 'ignores dates before the plan and courses outside it' do
      expect(spot(monday_course, monday - 1)).to be_nil
      expect(spot(create(:course, category:), monday)).to be_nil
    end

    it 'accepts times as well as dates' do
      expect(described_class.spot_for(course: monday_course, date: monday.in_time_zone.end_of_day).name).to eq('Bercy')
    end

    it 'keeps dated plans valid across seasons' do
      plan_for([create(:course, category:)], [bercy], starts_on: Date.new(2027, 9, 6), ends_on: Date.new(2027, 12, 19))

      expect(spot(monday_course, Date.new(2027, 9, 6))).to be_nil
      expect(described_class.count).to eq(3)
    end
  end

  describe 'fixed bounded cycles' do
    it 'accepts one spot with a start that is not a Monday' do
      plan = build(:training_spot_plan, platform:, starts_on: Date.new(2026, 11, 4), ends_on: Date.new(2026, 11, 24),
                                        courses: [monday_course], ordered_spot_ids: [bercy.id])

      expect(plan).to be_valid
      expect(plan.spot_on(Date.new(2026, 11, 20))).to eq(bercy)
    end

    it 'alternates cycles by using consecutive plans' do
      plan_for([monday_course], [bercy], starts_on: monday, ends_on: monday + 20)
      plan_for([monday_course], [austerlitz], starts_on: monday + 21, ends_on: monday + 41, name: 'Cycle 2')

      expect(described_class.spot_for(course: monday_course, date: monday + 20)).to eq(bercy)
      expect(described_class.spot_for(course: monday_course, date: monday + 21)).to eq(austerlitz)
    end
  end

  describe 'validations' do
    subject(:plan) { build(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id, austerlitz.id]) }

    it { is_expected.to be_valid }

    it 'requires a name, dates, a course and a spot' do
      plan = described_class.new(platform:)
      plan.valid?

      expect(plan.errors.attribute_names).to include(:name, :starts_on, :ends_on, :courses, :stops)
    end

    it 'requires the end date not to precede the start' do
      plan.ends_on = plan.starts_on - 1

      expect(plan).not_to be_valid
    end

    it 'uses the first spot for a partial week and advances on Monday' do
      plan.starts_on = monday + 1

      expect(plan).to be_valid
      expect(plan.spot_on(monday)).to be_nil
      expect(plan.spot_on(monday + 1)).to eq(bercy)
      expect(plan.spot_on(monday + 6)).to eq(bercy)
      expect(plan.spot_on(monday + 7)).to eq(austerlitz)
    end

    it 'rejects courses and spots from another platform' do
      other = create(:platform)
      foreign_course = create(:course, category: create(:category, platform: other, title: 'Other'))
      foreign_spot = create(:training_spot, platform: other)

      expect(build(:training_spot_plan, platform:, courses: [foreign_course])).not_to be_valid
      expect(build(:training_spot_plan, platform:, ordered_spot_ids: [foreign_spot.id])).not_to be_valid
    end

    it 'rejects a plan overlapping another plan for the same course' do
      plan_for([monday_course], [bercy], name: 'Existing')
      plan.starts_on = Date.new(2026, 12, 14)
      plan.ends_on = Date.new(2027, 1, 10)

      expect(plan).not_to be_valid
      expect(plan.errors.messages_for(:courses).join).to include('Existing')
    end

    it 'allows touching-free adjacent plans, other courses and other platforms' do
      plan_for([monday_course], [bercy])
      plan.starts_on = Date.new(2026, 12, 21)
      plan.ends_on = Date.new(2027, 1, 10)
      expect(plan).to be_valid

      other_course = build(:training_spot_plan, platform:, courses: [wednesday_course], ordered_spot_ids: [bercy.id])
      expect(other_course).to be_valid
    end

    it 'does not clash with itself when edited' do
      saved = plan_for([monday_course], [bercy, austerlitz])
      saved.ends_on += 7

      expect(saved).to be_valid
    end
  end

  describe 'reordering spots' do
    it 'replaces the stops in the submitted order' do
      plan = plan_for([monday_course], [bercy, austerlitz])

      plan.update!(ordered_spot_ids: [austerlitz.id, olympiades.id, bercy.id])

      expect(plan.reload.training_spots.order('training_spot_plan_stops.position').map(&:name))
        .to eq(%w[Austerlitz Olympiades Bercy])
    end

    it 'lets a spot appear twice' do
      plan = plan_for([monday_course], [bercy, austerlitz, bercy])

      expect(plan.reload.stops.map(&:position)).to eq([1, 2, 3])
    end
  end
end
