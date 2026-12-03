# frozen_string_literal: true

module SubscriptionsHelper
  ENROLLMENT_STEPS = 4

  # Page frame for the annual enrollment steps: courses, terms, medical certificate, payment.
  # Without a step it renders the header alone, for registrations outside annual enrollment.
  # Annual steps only open for the current season (AnnualSubscription#completion_open?), so the eyebrow uses it.
  # A helper rather than a layout partial, so lazy t('.key') lookups in the block stay relative to the calling view.
  def enrollment_step(title:, step: nil, step_label: nil, eyebrow: nil, lead: nil, &)
    tag.div(class: 'font-brand mx-auto max-w-xl rounded-2xl bg-canvas px-4 py-6 text-ink sm:px-8') do
      header = render('shared/page_header',
                      eyebrow: eyebrow || t('dashboard.terms.edit.year', year: Subscription.current_year, next_year: Subscription.next_year),
                      title:,
                      lead:,
                      steps: step && { current: step, total: ENROLLMENT_STEPS, label: step_label })
      header + capture(&)
    end
  end

  # The payment pages also serve camp and discovery registrations, which have no step 4.
  def payment_step_options(subscription, title:)
    return { title:, step: 4, step_label: t('dashboard.payments.new.step') } if subscription.is_a?(AnnualSubscription)

    { title:, eyebrow: subscription.description }
  end

  def subscriptions_year_select_options(year)
    options = (2019..Subscription.current_year).reverse_each.map { |y| ["#{y} - #{y + 1}", y] }
    options_for_select(options, year)
  end

  def subscriptions_status_select_options(status)
    options = Subscription.statuses.each_key.map { |key| [Subscription.human_attribute_name(key), key] }
    options_for_select(options, status)
  end

  def subscriptions_level_select_options(level)
    options_for_select(subscriptions_level_options, level)
  end

  def subscriptions_level_options
    Member.levels.each_key.map { |key| [Member.human_attribute_name(key), key] }
  end
end
