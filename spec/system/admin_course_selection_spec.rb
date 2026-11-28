# frozen_string_literal: true

require 'rails_helper'

describe 'Admin course selection', type: :system do
  let!(:platform) { create(:platform, domain: 'lvh.me') }
  let!(:admin) { create(:user, :admin, email: 'admin@example.com', password: 'surprise') }
  let!(:courses) { create_list(:course, 2, category: create(:category, platform:)) }

  around { |example| with_app_host('http://lvh.me') { example.run } }

  before do |example|
    if example.metadata[:js]
      driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400]
    else
      driven_by :rack_test
    end
    visit new_user_session_path
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: 'surprise'
    click_button 'Connexion'
    expect(page).to have_text('Bienvenue')
    visit new_admin_course_unavailability_period_path
  end

  context 'with JavaScript', js: true do
    it 'selects and clears every course and reflects partial selection' do
      check 'select_all_courses'
      courses.each { |course| expect(page).to have_checked_field("course_unavailability_period_course_ids_#{course.id}") }
      uncheck "course_unavailability_period_course_ids_#{courses.first.id}"
      expect(page).to have_css('#select_all_courses:indeterminate')
      check 'select_all_courses'
      uncheck 'select_all_courses'
      courses.each { |course| expect(page).to have_unchecked_field("course_unavailability_period_course_ids_#{course.id}") }
      expect(page).to have_no_button('Tout sélectionner')
    end
  end

  context 'without JavaScript' do
    it 'selects and clears courses without saving or losing the dates' do
      find('input[name="course_unavailability_period[starts_on]"]').set('2026-12-21')
      find('input[name="course_unavailability_period[ends_on]"]').set('2027-01-04')
      click_button 'Tout sélectionner'
      courses.each { |course| expect(page).to have_checked_field("course_unavailability_period_course_ids_#{course.id}") }
      click_button 'Tout désélectionner'
      courses.each { |course| expect(page).to have_unchecked_field("course_unavailability_period_course_ids_#{course.id}") }
      expect(find('input[name="course_unavailability_period[starts_on]"]').value).to eq('2026-12-21')
      expect(CourseUnavailabilityPeriod.count).to eq(0)
    end
  end
end
