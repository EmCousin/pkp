# frozen_string_literal: true

require 'rails_helper'

describe 'Navigation link management', type: :system do # rubocop:disable Metrics/BlockLength
  let!(:platform) { create(:platform, domain: 'lvh.me') }
  let!(:admin) { create(:user, :admin) }

  before do
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 900], options: { name: :chrome_without_javascript } do |options|
      options.add_preference('profile.managed_default_content_settings.javascript', 2)
    end
    platform.navigation_links.create!(label_fr: 'Infos', url: '/infos', position: 2)
  end

  around { |example| with_app_host('http://lvh.me') { example.run } }

  it 'adds a visitors-only link and changes its position without JavaScript' do
    visit new_user_session_path
    expect(page.evaluate_script('typeof window.Cable')).to eq('undefined')
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: admin.password
    click_button 'Connexion'

    find('summary', exact_text: 'Admin').click
    click_link 'Éditeur du site'
    click_link 'Ajouter un lien'
    fill_in 'Libellé en français', with: 'Nous contacter'
    fill_in 'Libellé en anglais', with: 'Contact us'
    fill_in 'Adresse du lien', with: '/contact'
    select 'Personnes non connectées', from: 'Visibilité'
    click_button 'Sauvegarder'

    expect(page).to have_text('Lien ajouté.')
    expect(page).to have_no_link('Nous contacter')
    within('li', text: 'Nous contacter') { click_link 'Modifier' }
    fill_in 'Position', with: 1
    click_button 'Sauvegarder'
    click_button 'Déconnexion'
    expect(page).to have_current_path(new_user_session_path)

    with_mobile_viewport do
      expect(page).to have_no_link('Nous contacter')
      find('summary', text: 'Menu principal', visible: true).click
      expect(all('nav a', text: /Nous contacter|Infos/).map(&:text)).to eq(['Nous contacter', 'Infos'])
    end
  end
end
