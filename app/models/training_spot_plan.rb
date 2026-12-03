# frozen_string_literal: true

# Where a group of courses trains between two dates.
#
# The stops are the rounds of the plan. Week 1 (the Monday-to-Sunday week of
# starts_on) uses the first stop, week 2 the second, and so on, wrapping around.
# A plan with one stop is a fixed place for the whole period. Every weekday of a
# course group therefore shares the same place, and a group that rotates in a
# different order (women's classes, for instance) gets its own plan.
class TrainingSpotPlan < ApplicationRecord
  belongs_to :platform
  has_many :training_spot_plan_courses, dependent: :destroy
  has_many :courses, through: :training_spot_plan_courses
  has_many :stops, -> { order(:position) }, class_name: 'TrainingSpotPlanStop', dependent: :destroy,
                                            autosave: true, inverse_of: :training_spot_plan
  has_many :training_spots, through: :stops

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 255 }
  validates :starts_on, :ends_on, presence: true
  validates :ends_on, comparison: { greater_than_or_equal_to: :starts_on }, allow_nil: true, if: :starts_on?
  validates :courses, presence: true
  validates :stops, presence: true
  validates_each :courses, if: :platform do |plan, attribute, courses|
    plan.errors.add(attribute, :wrong_platform) unless courses.all? { |course| course.platform == plan.platform }
  end
  validate :rotation_starts_on_monday
  validate :no_overlapping_plan_for_courses

  scope :covering, ->(date) { where(starts_on: ..date, ends_on: date..) }

  # The spot where +course+ trains on +date+, or nil when no plan covers that day.
  def self.spot_for(course:, date:)
    date = date.to_date
    plan = covering(date).joins(:training_spot_plan_courses)
                         .where(training_spot_plan_courses: { course_id: course.id })
                         .includes(stops: :training_spot).first
    plan&.spot_on(date)
  end

  def spot_on(date)
    return unless date.between?(starts_on, ends_on)

    rounds = persisted_stops
    return if rounds.empty?

    week = (date.beginning_of_week(:monday) - starts_on.beginning_of_week(:monday)).to_i / 7
    rounds[week % rounds.size].training_spot
  end

  def ordered_spot_ids
    persisted_stops.map(&:training_spot_id)
  end

  def ordered_spot_ids=(ids)
    stops.each(&:mark_for_destruction)
    Array(ids).compact_blank.each.with_index(1) { |id, position| stops.build(training_spot_id: id, position:) }
  end

  private

  def persisted_stops
    stops.reject(&:marked_for_destruction?).sort_by(&:position)
  end

  def rotation_starts_on_monday
    return unless starts_on && persisted_stops.size > 1

    errors.add(:starts_on, :must_be_monday) unless starts_on.monday?
  end

  def no_overlapping_plan_for_courses
    return unless platform && starts_on && ends_on && course_ids.any?

    names = overlapping_plans.pluck(:name)
    errors.add(:courses, :overlapping, plans: names.to_sentence) if names.any?
  end

  def overlapping_plans
    shared_course_plans = TrainingSpotPlanCourse.where(course_id: course_ids).select(:training_spot_plan_id)
    platform.training_spot_plans.where.not(id:).where(starts_on: ..ends_on, ends_on: starts_on..)
            .where(id: shared_course_plans).order(:starts_on, :id)
  end
end
