# frozen_string_literal: true

class TrainingSpotPlanCourse < ApplicationRecord
  belongs_to :training_spot_plan
  belongs_to :course

  validates :course_id, uniqueness: { scope: :training_spot_plan_id }
end
