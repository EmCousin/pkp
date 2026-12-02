# frozen_string_literal: true

require 'uri'

class NavigationLink < ApplicationRecord
  MAX_POSITION = 2_147_483_647

  belongs_to :platform
  has_many :labels, class_name: 'NavigationLinkLabel', inverse_of: :navigation_link, dependent: :destroy
  accepts_nested_attributes_for :labels, allow_destroy: true

  enum :placement, { menu: 'menu', footer: 'footer' }, default: :menu, validate: true
  enum :audience, { everyone: 'everyone', signed_in: 'signed_in', signed_out: 'signed_out' },
       default: :everyone, validate: true

  normalizes :url, with: ->(value) { value.strip }

  validates :url, presence: true, length: { maximum: 2048 }
  validates :position, numericality: { only_integer: true, in: 1..MAX_POSITION }
  validate :validate_destination
  validate :validate_labels

  scope :ordered, -> { order(:position, :id) }
  scope :visible_to, ->(signed_in:) { where(audience: [:everyone, signed_in ? :signed_in : :signed_out]) }

  def label(locale = I18n.locale)
    labels.find { |label| label.locale&.casecmp?(locale.to_s) }&.text ||
      labels.find(&:default_locale?)&.text
  end

  private

  def validate_labels
    active_labels = labels.reject(&:marked_for_destruction?)
    errors.add(:labels, :missing_default, locale_key: I18n.default_locale) unless active_labels.any?(&:default_locale?)

    locale_keys = active_labels.filter_map { |label| label.locale.presence&.downcase }
    errors.add(:labels, :duplicate_locale) if locale_keys.uniq.size != locale_keys.size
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
