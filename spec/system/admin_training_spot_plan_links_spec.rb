# frozen_string_literal: true

require 'rails_helper'

describe 'Training spot plan links', type: :system do
  it 'opens the course and training spot admin pages from the plan without JavaScript' do
    driven_by :rack_test
    platform = Platform.find_or_create_by!(domain: 'example.com') { |record| record.name = 'Parkour Paris' }
    admin = create(:user, :admin)
    plan = create(:training_spot_plan, platform:)
    course = plan.courses.first
    spot = plan.training_spots.first

    visit 'http://example.com/users/sign_in'
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: admin.password
    click_button 'Connexion'

    visit "http://example.com#{admin_training_spot_plans_path}"
    within('article ul') { click_link course.title }
    expect(page).to have_current_path(admin_course_path(course))
    visit "http://example.com#{admin_training_spot_plans_path}"
    within('article ol') { click_link spot.name }
    expect(page).to have_current_path(admin_training_spot_path(spot))
    expect(page).to have_selector('h1', text: spot.name)
  end
end
