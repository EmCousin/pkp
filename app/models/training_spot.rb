# frozen_string_literal: true

class TrainingSpot < ApplicationRecord
  belongs_to :platform
  has_many :training_spot_plan_stops, dependent: :restrict_with_error
  has_many :training_spot_plans, through: :training_spot_plan_stops

  normalizes :name, with: ->(name) { name.strip }
  normalizes :map_url, with: ->(url) { url.strip.presence }

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: { scope: :platform_id, case_sensitive: false }
  validates :latitude, numericality: { greater_than_or_equal_to: -90, less_than_or_equal_to: 90 }, allow_nil: true
  validates :longitude, numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }, allow_nil: true
  validates :latitude, presence: true, if: :longitude?
  validates :longitude, presence: true, if: :latitude?
  validates :map_url, length: { maximum: 2048 }
  validate :map_url_must_be_http, if: :map_url?

  def safe_directions_url
    return map_url if map_url? && http_map_url?
    return unless latitude? && longitude?

    "https://www.google.com/maps/search/?#{URI.encode_www_form(api: 1, query: "#{latitude.to_s('F')},#{longitude.to_s('F')}")}"
  end

  private

  def map_url_must_be_http
    errors.add(:map_url, :invalid) unless http_map_url?
  end

  def http_map_url?
    uri = URI.parse(map_url)
    uri.is_a?(URI::HTTP) && uri.host.present?
  rescue URI::InvalidURIError
    false
  end
end
