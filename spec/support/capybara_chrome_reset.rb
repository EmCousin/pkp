# frozen_string_literal: true

require 'capybara/selenium/driver_specializations/chrome_driver'

# Remove once Capybara ships a fix: https://github.com/teamcapybara/capybara/issues/2865
module CapybaraChromeReset
  private

  def execute_cdp(command, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => e
    raise unless command == 'Storage.clearDataForOrigin' && params[:origin] == '*' &&
                 e.message.include?('* is not a valid URL')

    execute_cdp('Network.clearBrowserCookies')
    return unless params[:storageTypes].split(',').include?('local_storage')

    chrome_visited_origins.each do |origin|
      execute_cdp(command, origin: origin, storageTypes: 'local_storage')
    end
  end

  def chrome_visited_origins
    execute_cdp('Page.getNavigationHistory').fetch('entries').filter_map do |entry|
      uri = Addressable::URI.parse(entry.fetch('url'))
      uri.origin if %w[http https].include?(uri.scheme) && uri.host
    end.uniq
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeReset)
