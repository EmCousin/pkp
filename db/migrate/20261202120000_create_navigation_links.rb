# frozen_string_literal: true

class CreateNavigationLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :navigation_links do |t|
      t.references :platform, null: false, foreign_key: true, index: false
      t.string :placement, null: false
      t.string :audience, null: false
      t.integer :position, null: false
      t.string :label_fr, null: false
      t.string :label_en
      t.string :url, null: false
      t.timestamps

      t.index %i[platform_id placement position]
      t.check_constraint "placement IN ('menu', 'footer')", name: :navigation_links_valid_placement
      t.check_constraint "audience IN ('everyone', 'signed_in', 'signed_out')", name: :navigation_links_valid_audience
      t.check_constraint 'position > 0', name: :navigation_links_positive_position
    end

    reversible do |direction|
      direction.up { backfill_agenda }
    end
  end

  private

  def backfill_agenda
    execute <<~SQL
      INSERT INTO navigation_links (platform_id, placement, audience, position, label_fr, label_en, url, created_at, updated_at)
      SELECT platforms.id, defaults.placement, defaults.audience, 1, 'Agenda', 'Schedule',
             'https://www.parkourparis.fr/agenda', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM platforms
      CROSS JOIN (VALUES ('menu', 'signed_in'), ('footer', 'everyone')) AS defaults(placement, audience)
    SQL
  end
end
