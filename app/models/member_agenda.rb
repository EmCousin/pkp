# frozen_string_literal: true

# Monthly projection of the schedule of an account's members.
#
# Course dates are derived from each course's weekday and the member's current confirmed
# registrations. For past months this is a reconstruction from current data, not a record of
# attendance: later changes to a course or registration also change the past dates shown.
class MemberAgenda
  PARIS = 'Europe/Paris'
  MONTH_FORMAT = /\A(\d{4})-(0[1-9]|1[0-2])\z/
  COURSE_TIME = /\b([01]?\d|2[0-3])(?:h([0-5]\d)?|:([0-5]\d))\b/i

  # One course occurrence or one camp, with every owned member registered to it.
  Entry = Data.define(:starts_on, :ends_on, :title, :kind, :source_id, :source, :cancelled, :members) do # rubocop:disable Lint/DataDefineOverride
    def camp? = kind == :camp
    def course? = kind == :course
  end

  attr_reader :today, :month

  def self.for(user:, platform:, month: nil)
    members = user.members.active.where(platform:).with_attached_avatar
    subscriptions = Subscription.confirmed.where(member: members)
                                .includes(:camp, courses: :course_unavailability_periods)
    new(platform:, members:, subscriptions:, month:)
  end

  def self.parse_month(value)
    match = MONTH_FORMAT.match(value.to_s)
    Date.new(match[1].to_i, match[2].to_i, 1) if match
  end

  def self.month_param(date) = date.strftime('%Y-%m')

  def initialize(platform:, members:, subscriptions:, month: nil, today: Time.find_zone!(PARIS).today)
    @platform = platform
    @members_by_id = members.index_by(&:id)
    @subscriptions = subscriptions.to_a
    @today = today
    @month = (month || today).beginning_of_month
  end

  def window
    month..month.end_of_month
  end

  def current_month? = month == today.beginning_of_month
  delegate :prev_month, :next_month, to: :month

  def entries
    @entries ||= (course_entries + camp_entries).sort_by do |entry|
      [[entry.starts_on, window.begin].max, minutes_for(entry), entry.title, entry.source_id]
    end
  end

  def find_entry(kind:, source_id:, starts_on:)
    entries.find { |entry| entry.kind.to_s == kind && entry.source_id == source_id && entry.starts_on == starts_on }
  end

  def training_spot_for(entry)
    return unless entry.course? && !entry.cancelled

    training_plans_by_course.fetch(entry.source_id, []).each do |assignment|
      spot = assignment.training_spot_plan.spot_on(entry.starts_on)
      return spot if spot
    end
    nil
  end

  def calendar_days
    dates = window.begin.beginning_of_week(:monday)..window.end.end_of_week(:monday)
    days = entries_by_day
    dates.map { |date| [date, days[date]] }
  end

  private

  def training_plans_by_course
    @training_plans_by_course ||= begin
      course_ids = entries.select(&:course?).map(&:source_id).uniq
      plans = @platform.training_spot_plans.where(starts_on: ..window.end, ends_on: window.begin..)
      TrainingSpotPlanCourse.where(course_id: course_ids, training_spot_plan: plans)
                            .includes(training_spot_plan: { stops: :training_spot }).group_by(&:course_id)
    end
  end

  def minutes_for(entry)
    return -1 if entry.camp?

    time = COURSE_TIME.match(entry.title)
    return 24 * 60 unless time

    (time[1].to_i * 60) + (time[2] || time[3]).to_i
  end

  def entries_by_day
    dates = window
    entries.each_with_object(dates.index_with { [] }) do |entry, days|
      first = [entry.starts_on, dates.begin].max
      last = [entry.ends_on || entry.starts_on, dates.end].min
      (first..last).each { |date| days.fetch(date) << entry }
    end
  end

  def course_entries
    groups = {}
    @subscriptions.each do |subscription|
      next unless subscription.is_a?(AnnualSubscription) && subscription.parent_subscription_id.nil?

      subscription.courses.each { |course| collect_course_dates(groups, course, subscription) }
    end
    groups.values.map { |group| build_entry(group) }
  end

  def collect_course_dates(groups, course, subscription)
    course_dates(course).each do |date|
      next if vacation?(date) || Subscription.current_year(date) != subscription.year
      next unless course.active? || date < today

      group = groups[[course.id, date]] ||= { kind: :course, source: course, starts_on: date, ends_on: nil,
                                              cancelled: unavailable?(course, date), members: [] }
      group[:members] << @members_by_id.fetch(subscription.member_id)
    end
  end

  def course_dates(course)
    weekday = Course.weekdays.fetch(course.weekday)
    first_date = window.begin + ((weekday - window.begin.cwday) % 7)
    first_date.step(window.end, 7)
  end

  def vacation?(date)
    date.month.in?(Course::VACATION_MONTHS) && !date.before?(Course.vacation_start(date.year).to_date)
  end

  def unavailable?(course, date)
    course.course_unavailability_periods.any? { |period| date.between?(period.starts_on, period.ends_on) }
  end

  def camp_entries
    groups = {}
    @subscriptions.each do |subscription|
      camp = subscription.camp
      next unless camp && camp_in_window?(camp)

      group = groups[camp.id] ||= { kind: :camp, source: camp, starts_on: camp.starts_at, ends_on: camp.ends_at,
                                    cancelled: false, members: [] }
      group[:members] << @members_by_id.fetch(subscription.member_id)
    end
    groups.values.map { |group| build_entry(group) }
  end

  def build_entry(group)
    source = group.fetch(:source)
    members = group.fetch(:members).uniq.sort_by { |member| [member.full_name, member.id] }
    Entry.new(**group, title: source.title, source_id: source.id, members:)
  end

  def camp_in_window?(camp)
    camp.starts_at? && camp.ends_at? && !camp.starts_at.after?(window.end) && !camp.ends_at.before?(window.begin)
  end
end
