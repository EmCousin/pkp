# frozen_string_literal: true

module ApplicationHelper
  def countries_by_name
    TZInfo::Country.all.sort_by(&:name)
  end

  def number_to_euros(number)
    number_to_currency(number, unit: '€', separator: ',', format: '%n %u')
  end

  def visible_navigation_links
    return {} unless Current.platform

    Current.platform.navigation_links.visible_to(signed_in: user_signed_in?).includes(:navigation_link_labels).ordered.group_by(&:placement)
  end
end
