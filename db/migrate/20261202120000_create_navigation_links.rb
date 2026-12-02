# frozen_string_literal: true

class CreateNavigationLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :site_builder_navigation_links do |t|
      t.references :platform, null: false, foreign_key: true, index: false
      t.string :type, null: false
      t.string :audience, null: false
      t.integer :position, null: false
      t.string :url, null: false
      t.timestamps

      t.index %i[platform_id type position]
      t.check_constraint "audience IN ('everyone', 'signed_in', 'signed_out')", name: :navigation_links_valid_audience
      t.check_constraint 'position > 0', name: :navigation_links_positive_position
    end

    create_table :site_builder_navigation_link_labels do |t|
      t.references :navigation_link, null: false, foreign_key: { to_table: :site_builder_navigation_links }, index: false
      t.string :locale, null: false
      t.string :text, null: false
      t.timestamps

      t.index 'navigation_link_id, lower(locale)', unique: true, name: :index_navigation_link_labels_on_link_and_locale
    end

    reversible do |direction|
      direction.up { backfill_agenda }
    end
  end

  private

  def backfill_agenda
    execute <<~SQL
      WITH agenda_links AS (
        INSERT INTO site_builder_navigation_links (platform_id, type, audience, position, url, created_at, updated_at)
        SELECT platforms.id, defaults.type, defaults.audience, 1,
               'https://www.parkourparis.fr/agenda', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
        FROM platforms
        CROSS JOIN (VALUES ('SiteBuilder::MenuLink', 'signed_in'), ('SiteBuilder::FooterLink', 'everyone')) AS defaults(type, audience)
        RETURNING id
      )
      INSERT INTO site_builder_navigation_link_labels (navigation_link_id, locale, text, created_at, updated_at)
      SELECT agenda_links.id, labels.locale, labels.text, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM agenda_links
      CROSS JOIN (VALUES ('fr', 'Agenda'), ('en', 'Schedule')) AS labels(locale, text)
    SQL
  end
end
