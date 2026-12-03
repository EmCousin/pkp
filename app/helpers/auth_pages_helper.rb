# frozen_string_literal: true

module AuthPagesHelper
  # Page frame for the Devise pages: sign in, sign up, account, password, confirmation and unlock.
  # A helper rather than a layout partial, so lazy t('.key') lookups in the block stay relative to the calling view.
  def auth_page(title:, lead: nil, &)
    tag.div(class: 'font-brand mx-auto max-w-md rounded-2xl bg-canvas px-4 py-6 text-ink sm:px-8') do
      render('shared/page_header', eyebrow: t('auth_pages.eyebrow'), title:, lead:) + capture(&)
    end
  end
end
