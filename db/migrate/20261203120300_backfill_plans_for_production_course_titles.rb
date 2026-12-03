# frozen_string_literal: true

require_relative '20261203120200_backfill_parkour_paris_training_spot_plans'

class BackfillPlansForProductionCourseTitles < ActiveRecord::Migration[8.1]
  COURSE_GROUPS = <<~SQL.squish.freeze
    ('Adultes mixtes', 'Lundi Adultes Mixte 19h00 - 20h30', 1),
    ('Adultes mixtes', 'Mardi Adultes Mixte 19h00 - 20h30', 2),
    ('Adultes mixtes', 'Mercredi Adultes Mixte 19h00 - 20h30', 3),
    ('Adultes mixtes', 'Jeudi Adultes Mixte 19h00 - 20h30', 4),
    ('Adultes mixtes', 'Vendredi Adultes Mixte 19h00 - 20h30', 5),
    ('Adultes féminins', 'Lundi Adultes Féminin 19h00 - 20h30', 1),
    ('Ados', 'Mercredi Ados (10 - 12 ans) 14h15 - 15h30', 3),
    ('Ados', 'Mercredi Ados (13 - 15 ans) 14h15 - 15h30', 3),
    ('Ados', 'Samedi Ados A (10 - 12 ans) 14h15 - 15h30', 6),
    ('Ados', 'Samedi Ados A (13 - 15 ans) 14h15 - 15h30', 6),
    ('Ados', 'Samedi Ados B (10 - 12 ans) 16h00 - 17h15', 6),
    ('Ados', 'Samedi Ados B (13 - 15 ans) 16h00 - 17h15', 6),
    ('Kidz et Santé', 'Samedi Adultes (Parkour Santé) 9h30 - 10h45', 6),
    ('Kidz et Santé', 'Samedi Kidz (6-7 ans) 11h - 12h', 6),
    ('Kidz et Santé', 'Samedi Kidz (8 - 9 ans) 11h - 12h', 6)
  SQL

  def up
    execute format(BackfillParkourParisTrainingSpotPlans::INSERT_PLANS_TEMPLATE, course_groups: COURSE_GROUPS)
  end

  def down
    # Keep plans that admins may have edited after the backfill.
  end
end
