# frozen_string_literal: true

require 'rails_helper'

describe 'Accessibility foundations', type: :system do # rubocop:disable Metrics/BlockLength
  let!(:platform) { create(:platform, domain: 'lvh.me') }

  before { driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400] }
  around { |example| with_app_host('http://lvh.me') { example.run } }

  it 'does not overflow at a 320-pixel viewport' do
    with_mobile_viewport do
      visit new_user_session_path

      viewport_width = page.evaluate_script('document.documentElement.clientWidth')
      content_width = page.evaluate_script('document.documentElement.scrollWidth')

      expect(content_width).to be <= viewport_width
    end
  end

  it 'puts the open mobile menu in front of subscription actions' do
    original_size = page.current_window.size
    admin = create(:user, :admin)
    member = create(:member, user: admin, platform:)
    course = create(:course, category: create(:category, platform:))
    create(:subscription, member:, courses: [course])

    page.current_window.resize_to(740, 900)
    visit new_user_session_path
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: admin.password
    click_button 'Connexion'

    action = find('main a', exact_text: 'Accepter les conditions')
    find('nav summary', text: 'Menu principal').click
    expect(page).to(have_selector('nav') { nav_at_center_of?(action) })
  ensure
    page.current_window.resize_to(*original_size) if original_size
  end

  def nav_at_center_of?(element)
    page.evaluate_script(<<~JS, element)
      (({ x, y, width, height }) => Boolean(document.elementFromPoint(x + width / 2, y + height / 2)?.closest('nav')))(
        arguments[0].getBoundingClientRect()
      )
    JS
  end
end
