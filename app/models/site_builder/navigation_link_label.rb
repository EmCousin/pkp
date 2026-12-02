# frozen_string_literal: true

class SiteBuilder
  class NavigationLinkLabel < SiteBuilder
    belongs_to :navigation_link

    normalizes :locale, :text, with: ->(value) { value.strip }

    validates :locale, presence: true, length: { maximum: 255 }
    validates :text, presence: true, length: { maximum: 100 }
    validate :validate_locale
    validate :validate_locale_unchanged, on: :update

    def default_locale?
      locale&.casecmp?(I18n.default_locale.to_s)
    end

    private

    def validate_locale
      return if locale.blank? || I18n::Locale::Tag::Rfc4646.tag(locale)

      errors.add(:locale, :invalid_tag)
    end

    def validate_locale_unchanged
      errors.add(:locale, :fixed) if will_save_change_to_locale?
    end
  end
end
