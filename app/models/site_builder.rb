# frozen_string_literal: true

class SiteBuilder < ApplicationRecord
  self.abstract_class = true
  self.table_name_prefix = 'site_builder_'
end
