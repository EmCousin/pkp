# frozen_string_literal: true

require 'uri'

class NavigationLink < ApplicationRecord
  MAX_POSITION = 2_147_483_647

  belongs_to :platform

  enum :placement, { menu: 'menu', footer: 'footer' }, default: :menu, validate: true
  enum :audience, { everyone: 'everyone', signed_in: 'signed_in', signed_out: 'signed_out' },
       default: :everyone, validate: true

  normalizes :label_fr, :label_en, :url, with: ->(value) { value.strip }

  validates :label_fr, presence: true, length: { maximum: 100 }
  validates :label_en, length: { maximum: 100 }, allow_blank: true
  validates :url, presence: true, length: { maximum: 2048 }
  validates :position, numericality: { only_integer: true, in: 1..MAX_POSITION }
  validate :validate_destination

  scope :ordered, -> { order(:position, :id) }
  scope :visible_to, ->(signed_in:) { where(audience: [:everyone, signed_in ? :signed_in : :signed_out]) }

  def label(locale = I18n.locale)
    locale.to_s == 'en' ? label_en.presence || label_fr : label_fr
  end

  private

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
