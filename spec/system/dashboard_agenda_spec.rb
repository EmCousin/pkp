# frozen_string_literal: true

require 'rails_helper'

describe 'Member agenda navigation', type: :system do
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
    expect(page).to have_text('Aucun cours ni stage à venir.')

    click_link 'Retour'
    expect(page).to have_current_path(dashboard_path)
  end
end
