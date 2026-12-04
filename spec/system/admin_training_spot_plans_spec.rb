# frozen_string_literal: true

require 'rails_helper'

describe 'Training spot rotation form', type: :system do
  it 'removes a spot from a draft and saves a Tuesday start without JavaScript' do
    driven_by :selenium, using: :headless_chrome, options: { name: :chrome_without_javascript } do |options|
      options.add_preference('profile.managed_default_content_settings.javascript', 2)
    end
    platform = create(:platform, domain: 'lvh.me')
    admin = create(:user, :admin)
    choices = %w[Bercy Austerlitz Olympiades].map { |name| create(:training_spot, platform:, name:) }
    plan = create(:training_spot_plan, platform:, ordered_spot_ids: choices.map(&:id))

    with_app_host('http://lvh.me') do
      visit new_user_session_path
      fill_in 'user_email', with: admin.email
      fill_in 'user_password', with: admin.password
      click_button 'Connexion'
      expect(page).to have_current_path(dashboard_path)

      visit edit_admin_training_spot_plan_path(plan)
      find('button[aria-label="Retirer le lieu de la semaine 2"]').click
      # Wait for the re-rendered form first: the old page also has a "Semaine 2" select.
      expect(page).to have_no_select('Semaine 3')
      expect(page).to have_select('Semaine 2', selected: 'Olympiades')
      expect(plan.reload.ordered_spot_ids).to eq(choices.map(&:id))
      fill_in 'training_spot_plan_starts_on', with: Date.new(2026, 11, 3)
      click_button 'Sauvegarder'

      expect(page).to have_current_path(admin_training_spot_plans_path)
      expect(plan.reload).to have_attributes(starts_on: Date.new(2026, 11, 3), ordered_spot_ids: [choices.first.id, choices.last.id])
    end
  end
end
