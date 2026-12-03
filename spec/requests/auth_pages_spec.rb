# frozen_string_literal: true

require 'rails_helper'

describe 'Sign-in and account pages', type: :request do
  include Devise::Test::IntegrationHelpers

  let!(:platform) { create(:platform, domain: 'www.example.com') }

  it 'renders the sign-in form in the shared frame' do
    get new_user_session_path

    page = response.parsed_body
    expect(page.at_css('.eyebrow').text).to eq('Parkour Paris')
    expect(page.at_css('h1').text).to eq('Connexion')
    expect(page.at_css('form.card #user_email.input')).to be_present
    expect(page.at_css('form.card #user_password.input')).to be_present
    expect(page.at_css('input.btn-primary[type=submit]')['value']).to eq('Connexion')
    expect(page.css('ul a.link').map(&:text)).to include('Inscription', match(/\AMot de passe oublié/))
  end

  it 'renders the sign-up form with the terms checkbox and one primary button' do
    get new_user_registration_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq("S'inscrire")
    %w[first_name last_name email email_confirmation password password_confirmation].each do |field|
      expect(page.at_css("label[for=user_#{field}] + #user_#{field}.input")).to be_present
    end
    expect(page.at_css('input#user_terms_of_service.checkbox')).to be_present
    expect(page.css('.btn-primary').map { |button| button['value'] }).to eq(['Inscription'])
  end

  it 'shows the errors next to each field when sign-up fails' do
    post user_registration_path, params: { user: { first_name: '', last_name: '', email: 'not-an-email' } }

    page = response.parsed_body
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css('#user_first_name').ancestors('.field').first.at_css('ul.field-error')).to be_present
    expect(page.at_css('#user_terms_of_service').ancestors('.mb-5').first.at_css('ul.field-error')).to be_present
  end

  it 'renders the account form with the account deletion section' do
    sign_in create(:user)

    get edit_user_registration_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq('Modifier mon compte')
    expect(page.at_css('#user_current_password')['aria-describedby']).to eq('current-password-hint')
    expect(page.at_css('input.btn-primary[type=submit]')['value']).to eq('Sauvegarder')
    expect(page.at_css('section[aria-labelledby=cancel-account-title] .btn-danger')).to be_present
  end

  it 'renders the password reset request form' do
    get new_user_password_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to start_with('Mot de passe oublié')
    expect(page.at_css('form.card #user_email.input')).to be_present
  end
end
