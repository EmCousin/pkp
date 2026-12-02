# frozen_string_literal: true

class MemberAgenda
  WINDOW_DAYS = 30
  PARIS = 'Europe/Paris'

  Entry = Data.define(:starts_on, :ends_on, :title, :kind, :cancelled, :member) do
    def camp? = kind == :camp
  end

  attr_reader :members, :today

  def initialize(members:, subscriptions:, today: Time.find_zone!(PARIS).today)
    @members = members.to_a
    @subscriptions = subscriptions.to_a
    @today = today
  end

  def entries
    @entries ||= (course_entries + camp_entries).sort_by do |entry|
      [[entry.starts_on, today].max, entry.camp? ? 0 : 1, entry.title, entry.member.full_name]
    end
  end

  def calendar_days
    dates = window.begin.beginning_of_week(:monday)..window.end.end_of_week(:monday)
    days = entries_by_day
    dates.map { |date| [date, days[date]] }
  end

  def window
    today..(today + (WINDOW_DAYS - 1))
  end

  private

  def entries_by_day
    dates = window
    entries.each_with_object(dates.index_with { [] }) do |entry, days|
      first = [entry.starts_on, dates.begin].max
      last = [entry.ends_on || entry.starts_on, dates.end].min
      (first..last).each { |date| days.fetch(date) << entry }
    end
  end

  def course_entries
    @subscriptions.each_with_object([]) do |subscription, entries|
      next unless subscription.is_a?(AnnualSubscription) && subscription.parent_subscription_id.nil?

      subscription.courses.each do |course|
        append_course_entries(entries, course, subscription) if course.active?
      end
    end
  end

  def append_course_entries(entries, course, subscription)
    course_dates(course).each do |date|
      next if vacation?(date) || Subscription.current_year(date) != subscription.year

      entries << Entry.new(starts_on: date, ends_on: nil, title: course.title, kind: :course,
                           cancelled: unavailable?(course, date), member: subscription.member)
    end
  end

  def course_dates(course)
    weekday = Course.weekdays.fetch(course.weekday)
    first_date = today + ((weekday - today.cwday) % 7)
    first_date.step(window.end, 7)
  end

  def vacation?(date)
    date.month.in?(Course::VACATION_MONTHS) && !date.before?(Course.vacation_start(date.year).to_date)
  end

  def unavailable?(course, date)
    course.course_unavailability_periods.any? { |period| date.between?(period.starts_on, period.ends_on) }
  end

  def camp_entries
    @subscriptions.filter_map do |subscription|
      camp = subscription.camp
      next unless camp && camp_in_window?(camp)

      Entry.new(starts_on: camp.starts_at, ends_on: camp.ends_at, title: camp.title, kind: :camp,
                cancelled: false, member: subscription.member)
    end.uniq
  end

  def camp_in_window?(camp)
    camp.starts_at? && camp.ends_at? && !camp.starts_at.after?(window.end) && !camp.ends_at.before?(today)
  end
end
