# frozen_string_literal: true

module AttendanceHelper
  # Class names stay literal so Tailwind keeps them in the build.
  ATTENDANCE_SEGMENT_CLASSES = {
    present: 'segment segment-success',
    excused: 'segment segment-warning',
    absent: 'segment segment-danger'
  }.freeze

  ATTENDANCE_TONES = { present: :success, excused: :warning, absent: :danger }.freeze

  def attendance_segment_class(status)
    ATTENDANCE_SEGMENT_CLASSES.fetch(status.to_sym, 'segment segment-neutral')
  end

  def attendance_label(status)
    t("activerecord.attributes.attendance_record.statuses.#{status}")
  end

  def attendance_emoji(status)
    AttendanceRecord::STATUS_STYLES.fetch(status.to_sym)[:emoji]
  end

  def attendance_badge(status)
    badge_tag attendance_label(status), tone: ATTENDANCE_TONES.fetch(status.to_sym, :neutral)
  end
end
