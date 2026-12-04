# frozen_string_literal: true

module AdminPagesHelper
  ADMIN_PAGE_WIDTHS = {
    narrow: 'max-w-2xl',
    medium: 'max-w-4xl',
    wide: 'max-w-6xl'
  }.freeze

  # Page frame for the admin and coach pages: the canvas card, an eyebrow, the title, an optional lead,
  # and optional actions next to the title (stacked under it on phones).
  # A helper rather than a layout partial, so lazy t('.key') lookups in the block stay relative to the calling view.
  def admin_page(title:, lead: nil, eyebrow: t('admin_pages.eyebrow'), width: :wide, actions: nil, &)
    tag.div(class: "mx-auto #{ADMIN_PAGE_WIDTHS.fetch(width)} rounded-2xl bg-canvas px-4 py-6 sm:px-8") do
      admin_page_header(title:, lead:, eyebrow:, actions:) + capture(&)
    end
  end

  private

  def admin_page_header(title:, lead:, eyebrow:, actions:)
    tag.header(class: 'mb-6 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between') do
      heading = tag.div(class: 'min-w-0') do
        safe_join([eyebrow && tag.p(eyebrow, class: 'eyebrow'),
                   tag.h1(title, class: 'page-title'),
                   lead && tag.p(lead, class: 'page-lead')].compact)
      end
      actions ? heading + tag.div(actions, class: 'flex shrink-0 flex-wrap gap-2') : heading
    end
  end
end
