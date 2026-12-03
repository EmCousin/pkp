# frozen_string_literal: true

require 'rails_helper'

describe 'Member agenda navigation', type: :system do # rubocop:disable Metrics/BlockLength
  it 'opens the agenda from the dashboard and returns without JavaScript' do
    driven_by :rack_test
    Platform.find_or_create_by!(domain: 'example.com') { |platform| platform.name = 'Parkour Paris' }
    user = create(:user, password: 'surprise')

    visit 'http://example.com/users/sign_in'
    fill_in 'user_email', with: user.email
    fill_in 'user_password', with: 'surprise'
    click_button 'Connexion'

    click_link 'Voir mon agenda'
    expect(page).to have_current_path(dashboard_agenda_path)
    expect(page).to have_selector('h1', text: 'Mon agenda')
    expect(page).to have_text('Aucun cours ni stage ce mois-ci.')

    click_link 'Retour'
    expect(page).to have_current_path(dashboard_path)
  end

  it 'navigates months and opens an entry with plain links, without JavaScript' do
    driven_by :rack_test
    platform = Platform.find_or_create_by!(domain: 'example.com') { |record| record.name = 'Parkour Paris' }
    user = create(:user, password: 'surprise', phone_number: '+33612345678')
    member = create(:member, user:, platform:, first_name: 'Clarence', last_name: 'Asselin')
    course = create(:course, category: create(:category, platform:), title: 'Adultes mercredi 19h', weekday: :mercredi)
    create(:pricing, category: course.category)
    create(:subscription, member:, courses: [course], status: :confirmed, year: Subscription.current_year(Date.new(2026, 11, 11)))

    visit 'http://example.com/users/sign_in'
    fill_in 'user_email', with: user.email
    fill_in 'user_password', with: 'surprise'
    click_button 'Connexion'

    visit "http://example.com#{dashboard_agenda_path(month: '2026-11')}"
    click_link 'Mois suivant'
    expect(page).to have_current_path(dashboard_agenda_path(month: '2026-12'))
    click_link 'Mois précédent'
    click_link 'Adultes mercredi 19h', match: :first
    expect(page).to have_selector('h1', text: 'Adultes mercredi 19h')
    expect(page).to have_text('Clarence Asselin')

    click_link 'Retour à mon agenda'
    expect(page).to have_current_path(dashboard_agenda_path(month: '2026-11'))
  end
end
