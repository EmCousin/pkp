# frozen_string_literal: true

class TrainingSpotPlanStop < ApplicationRecord
  belongs_to :training_spot_plan
  belongs_to :training_spot

  validates :position, numericality: { only_integer: true, greater_than: 0 }
  validate :spot_on_plan_platform

  private

  def spot_on_plan_platform
    return unless training_spot && training_spot_plan

    errors.add(:training_spot, :wrong_platform) unless training_spot.platform == training_spot_plan.platform
  end
end
