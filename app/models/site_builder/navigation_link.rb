# frozen_string_literal: true

require 'uri'

class SiteBuilder
  class NavigationLink < SiteBuilder
    PLACEMENTS = { 'menu' => 'SiteBuilder::MenuLink', 'footer' => 'SiteBuilder::FooterLink' }.freeze

    belongs_to :platform
    has_many :navigation_link_labels, dependent: :destroy
    accepts_nested_attributes_for :navigation_link_labels, allow_destroy: true

    enum :audience, { everyone: 'everyone', signed_in: 'signed_in', signed_out: 'signed_out' },
         default: :everyone, validate: true

    normalizes :url, with: ->(value) { value.strip }

    validates :type, inclusion: { in: PLACEMENTS.values }
    validates :url, presence: true, length: { maximum: 2048 }
    validates :position, numericality: { only_integer: true, in: 1..2_147_483_647 }
    validate :validate_destination
    validate :validate_labels

    scope :ordered, -> { order(:position, :id) }
    scope :visible_to, ->(signed_in:) { where(audience: [:everyone, signed_in ? :signed_in : :signed_out]) }

    def placement
      PLACEMENTS.key(type)
    end

    def label(locale = I18n.locale)
      navigation_link_labels.find { |label| label.locale&.casecmp?(locale.to_s) }&.text ||
        navigation_link_labels.find(&:default_locale?)&.text
    end

    private

    def validate_labels
      active_labels = navigation_link_labels.reject(&:marked_for_destruction?)
      errors.add(:navigation_link_labels, :missing_default, locale_key: I18n.default_locale) unless active_labels.any?(&:default_locale?)

      locale_keys = active_labels.filter_map { |label| label.locale.presence&.downcase }
      errors.add(:navigation_link_labels, :duplicate_locale) if locale_keys.uniq.size != locale_keys.size
    end

    def validate_destination
      return if url.blank? || safe_destination?

      errors.add(:url, :invalid_destination)
    end

    def safe_destination?
      return false if url.match?(/[\\[:space:][:cntrl:]]/)

      destination = URI.parse(url)
      return !url.start_with?('//') if url.start_with?('/')

      destination.is_a?(URI::HTTP) && destination.host.present? && destination.userinfo.nil?
    rescue URI::InvalidURIError
      false
    end
  end
end
