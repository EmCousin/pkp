# frozen_string_literal: true

require 'rails_helper'

describe 'Admin delete confirmations', type: :system do
  let!(:platform) { create(:platform, domain: 'lvh.me') }
  let!(:admin) { create(:user, :admin, email: 'admin@example.com', password: 'surprise') }
  let!(:member) { create(:member, platform:) }
  let!(:course) { create(:course, category: create(:category, platform:)) }
  let!(:subscription) { create(:subscription, member:, courses: [course]) }

  before { driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400] }

  around { |example| with_app_host('http://lvh.me') { example.run } }

  it 'keeps the subscription when the admin cancels the confirmation, and deletes it after accepting' do
    visit new_user_session_path
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: 'surprise'
    click_button 'Connexion'
    expect(page).to have_text('Bienvenue')

    visit admin_subscription_path(subscription)

    dismiss_confirm { click_button 'Supprimer' }
    expect(page).to have_current_path(admin_subscription_path(subscription))
    expect(Subscription).to exist(subscription.id)

    accept_confirm { click_button 'Supprimer' }
    expect(page).to have_no_current_path(admin_subscription_path(subscription))
    expect(Subscription.where(id: subscription.id).where.not(status: :archived)).not_to exist
  end
end
