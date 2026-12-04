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

  SUBSCRIPTION_STATUS_TONES = { pending: :warning, confirmed: :success, archived: :neutral }.freeze

  def subscription_status_badge(subscription)
    badge_tag Subscription.human_attribute_name(subscription.status), tone: SUBSCRIPTION_STATUS_TONES.fetch(subscription.status.to_sym, :neutral)
  end

  def subscription_payment_method_badge(subscription)
    return tag.span(t('defaults.na'), class: 'text-muted') unless subscription.payment_method?

    badge_tag Subscription.human_attribute_name(subscription.payment_method)
  end

  # Where the enrollment stands as a whole, for the admin subscription page.
  def subscription_completion_badge(subscription, medical_certificate:)
    if subscription.confirmed?
      badge_tag t('admin.subscriptions.show.confirmed_status'), tone: :success
    elsif subscription.pending_confirmation?(medical_certificate:)
      badge_tag t('admin.subscriptions.show.pending_confirmation_status'), tone: :warning
    elsif subscription.archived?
      badge_tag t('admin.subscriptions.show.archived_status')
    else
      badge_tag t('admin.subscriptions.show.incomplete_status'), tone: :danger
    end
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
