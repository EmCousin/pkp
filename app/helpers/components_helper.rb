# frozen_string_literal: true

# Markup for the shared components styled in app/assets/stylesheets/application.tailwind.css.
# Class names stay literal so Tailwind keeps them in the build.
module ComponentsHelper
  BADGE_CLASSES = {
    neutral: 'badge badge-neutral',
    brand: 'badge badge-brand',
    success: 'badge badge-success',
    warning: 'badge badge-warning',
    danger: 'badge badge-danger'
  }.freeze

  ALERT_CLASSES = {
    info: 'alert alert-info',
    success: 'alert alert-success',
    warning: 'alert alert-warning',
    danger: 'alert alert-danger'
  }.freeze

  def badge_tag(text, tone: :neutral)
    tag.span(text, class: BADGE_CLASSES.fetch(tone))
  end

  def alert_tag(tone: :info, title: nil, &)
    tag.div(class: ALERT_CLASSES.fetch(tone), role: tone == :danger ? 'alert' : 'status') do
      tag.div do
        safe_join([title && tag.strong(title, class: 'alert-title'), block_given? ? capture(&) : nil].compact)
      end
    end
  end

  def steps_tag(current:, total:, label:)
    bars = (1..total).map { |index| tag.span(class: class_names('step', 'step-done' => index <= current)) }

    tag.div do
      safe_join([
                  tag.div(safe_join(bars), class: 'steps', aria: { hidden: true }),
                  tag.p(t('components.steps.label', current:, total:, label:), class: 'mt-1.5 text-[13px] text-muted')
                ])
    end
  end
end
