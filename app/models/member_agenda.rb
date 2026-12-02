# frozen_string_literal: true

class MemberAgenda
  WINDOW_DAYS = 30
  PARIS = 'Europe/Paris'

  Entry = Data.define(:starts_on, :ends_on, :title, :kind, :cancelled, :member) do
    def camp? = kind == :camp
  end

  attr_reader :today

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

  def multiple_members?
    @members.many?
  end

  private

  def window
    today..(today + (WINDOW_DAYS - 1))
  end

  def course_entries
    annual_subscriptions.flat_map do |subscription|
      subscription.courses.select(&:active?).flat_map do |course|
        course_dates(course, subscription.year).map do |date|
          Entry.new(starts_on: date, ends_on: nil, title: course.title, kind: :course,
                    cancelled: unavailable?(course, date), member: subscription.member)
        end
      end
    end
  end

  def course_dates(course, year)
    weekday = Course.weekdays.fetch(course.weekday)
    window.select do |date|
      date.cwday == weekday && !vacation?(date) && Subscription.current_year(date) == year
    end
  end

  def vacation?(date)
    date >= Course.vacation_start(date.year).to_date && date.month.in?(Course::VACATION_MONTHS)
  end

  def unavailable?(course, date)
    course.course_unavailability_periods.any? { |period| date.between?(period.starts_on, period.ends_on) }
  end

  def annual_subscriptions
    @subscriptions.select { |s| s.is_a?(AnnualSubscription) && s.parent_subscription_id.nil? }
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
    camp.starts_at && camp.ends_at && camp.starts_at <= window.end && camp.ends_at >= today
  end
end
