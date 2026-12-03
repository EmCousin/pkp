# frozen_string_literal: true

class BackfillParkourParisTrainingSpotPlans < ActiveRecord::Migration[8.1]
  COURSE_GROUPS = <<~SQL.squish.freeze
    ('Adultes mixtes', 'Parkour Adults - Monday (19h00 - 20h30)', 1),
    ('Adultes mixtes', 'Parkour Adults - Tuesday (19h00 - 20h30)', 2),
    ('Adultes mixtes', 'Parkour Adults - Wednesday (19h00 - 20h30)', 3),
    ('Adultes mixtes', 'Parkour Adults - Thursday (19h00 - 20h30)', 4),
    ('Adultes mixtes', 'Parkour Adults - Friday (19h00 - 20h30)', 5),
    ('Adultes féminins', 'Parkour Féminin - Lundi (19h00 - 20h30)', 1),
    ('Ados', 'Parkour Ados - Mercredi (14h15 - 15h30)', 3),
    ('Ados', 'Parkour Ados - Samedi A (14h15 - 15h30)', 6),
    ('Ados', 'Parkour Ados - Samedi B (16h00 - 17h15)', 6),
    ('Kidz et Santé', 'Parkour Kidz - Samedi (11h00 - 12h00)', 6),
    ('Kidz et Santé', 'Parkour Santé - Samedi (9h30 - 10h45)', 6)
  SQL

  INSERT_PLANS_TEMPLATE = <<~SQL.squish.freeze
    WITH course_groups(group_name, title, weekday) AS (
      VALUES %<course_groups>s
    ), cycles(starts_on, ados_ends_on, ends_on, spot) AS (
      VALUES
        (DATE '2026-09-07', DATE '2026-10-18', DATE '2026-10-18', 'bercy'),
        (DATE '2026-11-02', DATE '2026-12-19', DATE '2026-12-20', 'austerlitz'),
        (DATE '2027-01-04', DATE '2027-02-07', DATE '2027-02-07', 'bercy'),
        (DATE '2027-02-22', DATE '2027-04-04', DATE '2027-04-04', 'austerlitz'),
        (DATE '2027-04-19', DATE '2027-06-27', DATE '2027-06-27', 'bercy')
    ), schedule(group_name, starts_on, ends_on, stops) AS (
      VALUES
        ('Adultes mixtes', DATE '2026-11-02', DATE '2026-12-20', ARRAY['bercy', 'austerlitz', 'olympiades']),
        ('Adultes féminins', DATE '2026-11-02', DATE '2026-12-20', ARRAY['austerlitz', 'olympiades', 'bercy'])
      UNION ALL SELECT 'Ados', starts_on, ados_ends_on, ARRAY[spot] FROM cycles
      UNION ALL SELECT 'Kidz et Santé', starts_on, ends_on, ARRAY[spot] FROM cycles
    ), candidates AS (
      SELECT platforms.id AS platform_id, schedule.group_name || ' 2026–2027' AS name,
             schedule.starts_on, schedule.ends_on, schedule.stops, array_agg(courses.id) AS course_ids
      FROM schedule
      JOIN course_groups USING (group_name)
      JOIN courses ON courses.title = course_groups.title AND courses.weekday = course_groups.weekday
      JOIN categories ON categories.id = courses.category_id
      JOIN platforms ON platforms.id = categories.platform_id
      WHERE (platforms.domain = 'parkourparis.fr' OR (platforms.domain = 'localhost' AND platforms.name = 'Parkour Paris'))
        AND courses.active
        AND NOT EXISTS (
          SELECT 1 FROM training_spot_plan_courses
          JOIN training_spot_plans ON training_spot_plans.id = training_spot_plan_courses.training_spot_plan_id
          WHERE training_spot_plan_courses.course_id = courses.id
            AND training_spot_plans.starts_on <= schedule.ends_on
            AND training_spot_plans.ends_on >= schedule.starts_on
        )
        AND NOT EXISTS (
          SELECT 1 FROM unnest(schedule.stops) AS stop(name)
          WHERE NOT EXISTS (
            SELECT 1 FROM training_spots WHERE platform_id = platforms.id AND lower(training_spots.name) = stop.name
          )
        )
      GROUP BY platforms.id, schedule.group_name, schedule.starts_on, schedule.ends_on, schedule.stops
    ), plans AS (
      INSERT INTO training_spot_plans (platform_id, name, starts_on, ends_on, created_at, updated_at)
      SELECT platform_id, name, starts_on, ends_on, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM candidates
      RETURNING id, platform_id, name, starts_on, ends_on
    ), plan_courses AS (
      INSERT INTO training_spot_plan_courses (training_spot_plan_id, course_id, created_at, updated_at)
      SELECT plans.id, unnest(candidates.course_ids), CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM plans JOIN candidates USING (platform_id, name, starts_on, ends_on)
    )
    INSERT INTO training_spot_plan_stops (training_spot_plan_id, training_spot_id, position, created_at, updated_at)
    SELECT plans.id, training_spots.id, stop.position, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    FROM plans JOIN candidates USING (platform_id, name, starts_on, ends_on)
    CROSS JOIN LATERAL unnest(candidates.stops) WITH ORDINALITY AS stop(name, position)
    JOIN training_spots ON training_spots.platform_id = plans.platform_id AND lower(training_spots.name) = stop.name
  SQL

  def up
    execute format(INSERT_PLANS_TEMPLATE, course_groups: COURSE_GROUPS)
  end

  def down
    # Keep plans that admins may have edited after the backfill.
  end
end
