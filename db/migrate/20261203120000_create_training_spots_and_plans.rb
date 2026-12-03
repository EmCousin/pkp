# frozen_string_literal: true

class CreateTrainingSpotsAndPlans < ActiveRecord::Migration[8.1]
  def change
    create_table :training_spots do |t|
      t.references :platform, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.decimal :latitude, precision: 10, scale: 7
      t.decimal :longitude, precision: 10, scale: 7
      t.string :map_url
      t.timestamps

      t.index 'platform_id, lower(name)', unique: true, name: :index_training_spots_on_platform_and_name
      t.check_constraint '(latitude IS NULL) = (longitude IS NULL)', name: :training_spots_coordinates_together
      t.check_constraint 'latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180',
                         name: :training_spots_coordinates_in_range
    end

    create_table :training_spot_plans do |t|
      t.references :platform, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.date :starts_on, null: false
      t.date :ends_on, null: false
      t.timestamps

      t.index %i[platform_id starts_on ends_on]
      t.check_constraint 'starts_on <= ends_on', name: :training_spot_plans_valid_dates
    end

    create_table :training_spot_plan_courses do |t|
      t.references :training_spot_plan, null: false, foreign_key: true, index: false
      t.references :course, null: false, foreign_key: true
      t.timestamps

      t.index %i[training_spot_plan_id course_id], unique: true, name: :index_training_spot_plan_courses_on_plan_and_course
    end

    create_table :training_spot_plan_stops do |t|
      t.references :training_spot_plan, null: false, foreign_key: true, index: false
      t.references :training_spot, null: false, foreign_key: true
      t.integer :position, null: false
      t.timestamps

      t.index %i[training_spot_plan_id position], unique: true, name: :index_training_spot_plan_stops_on_plan_and_position
      t.check_constraint 'position > 0', name: :training_spot_plan_stops_positive_position
    end
  end
end
