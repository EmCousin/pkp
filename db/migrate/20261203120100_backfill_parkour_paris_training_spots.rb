# frozen_string_literal: true

class BackfillParkourParisTrainingSpots < ActiveRecord::Migration[8.1]
  INSERT_SPOTS = <<~SQL.squish.freeze
    INSERT INTO training_spots (platform_id, name, latitude, longitude, map_url, created_at, updated_at)
    SELECT platforms.id, spots.name, spots.latitude, spots.longitude, spots.map_url, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
    FROM platforms
    CROSS JOIN (VALUES
      ('Bercy', 48.837704, 2.379561, 'https://maps.google.com/maps?hl=fr&q=48.837704%2C%202.379561&source=calendar'),
      ('Austerlitz', 48.846126, 2.362819, 'https://maps.google.com/maps?hl=fr&q=48.846126%2C%202.362819&source=calendar'),
      ('Olympiades', 48.8261972, 2.3650053, 'https://maps.app.goo.gl/XGDxo3J16UDSFGbx9')
    ) AS spots(name, latitude, longitude, map_url)
    WHERE platforms.domain = 'parkourparis.fr'
       OR (platforms.domain = 'localhost' AND platforms.name = 'Parkour Paris')
    ON CONFLICT (platform_id, lower(name)) DO NOTHING
  SQL

  def up
    execute INSERT_SPOTS
  end

  def down
    # Keep spots that an admin may have edited or assigned to a plan.
  end
end
