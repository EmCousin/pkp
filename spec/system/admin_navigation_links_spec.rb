# frozen_string_literal: true

require 'rails_helper'

describe 'Navigation link management', type: :system do # rubocop:disable Metrics/BlockLength
  let!(:platform) { create(:platform, domain: 'lvh.me') }
  let!(:admin) { create(:user, :admin) }

  before do
    driven_by :selenium, using: :headless_chrome, screen_size: [1400, 900], options: { name: :chrome_without_javascript } do |options|
      options.add_preference('profile.managed_default_content_settings.javascript', 2)
    end
    SiteBuilder::MenuLink.create!(platform:, navigation_link_labels_attributes: [{ locale: 'fr', text: 'Infos' }], url: '/infos', position: 2)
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
    create_visitor_link

    expect(page).to have_title('Éditeur du site')
    expect(page).to have_no_link('Nous contacter')
    within('li', text: 'Nous contacter') { click_link 'Modifier' }
    expect(page).to have_field('Libellé traduit', with: 'Contact us')
    find('label', exact_text: 'Supprimer ce libellé').click
    fill_in 'Position', with: 1
    click_button 'Sauvegarder'
    expect(page).to have_title('Éditeur du site')
    expect(platform.navigation_links.find_by!(url: '/contact').navigation_link_labels.pluck(:locale)).to eq(['fr'])
    click_button 'Déconnexion'
    expect(page).to have_current_path(new_user_session_path)

    with_mobile_viewport do
      expect(page).to have_no_link('Nous contacter')
      find('summary', text: 'Menu principal', visible: true).click
      expect(all('nav a', text: /Nous contacter|Infos/).map(&:text)).to eq(['Nous contacter', 'Infos'])
    end
  end

  def create_visitor_link
    fill_in 'Libellé par défaut', with: 'Nous contacter'
    fill_in 'Adresse du lien', with: '/contact'
    click_button 'Ajouter un libellé'
    expect(page).to have_current_path(admin_navigation_links_path)
    within('fieldset > fieldset', text: 'Libellé 2') do
      fill_in 'Code de langue', with: 'en-CA'
      fill_in 'Libellé traduit', with: 'Contact us'
    end
    select 'Personnes non connectées', from: 'Visibilité'
    click_button 'Sauvegarder'
  end
end
