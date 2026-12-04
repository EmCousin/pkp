# frozen_string_literal: true

require 'rails_helper'

describe 'Admin page foundations', type: :request do
  include Devise::Test::IntegrationHelpers

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  it 'frames admin pages with the eyebrow, title and primary action' do
    get admin_navigation_links_path

    page = response.parsed_body
    header = page.at_css('main header')
    expect(header.at_css('.eyebrow').text).to eq('Administration')
    expect(header.at_css('h1.page-title')).to be_present
    expect(header.at_css('a.btn-primary')['href']).to eq(new_admin_navigation_link_path)
  end

  it 'labels the platform setting and ties its hint to the field' do
    get edit_admin_platform_path

    field = response.parsed_body.at_css('label[for=platform_medical_certificate_validity_seasons] + input.input')
    expect(field['aria-describedby']).to eq('platform-validity-hint')
  end

  it 'announces the missing pricing warning as a status' do
    create(:category)

    get admin_navigation_links_path

    expect(response.parsed_body.at_css('[role=status].bg-warning-soft a')['href']).to eq(admin_categories_path)
  end

  it 'draws the switch focus ring from the focusable checkbox' do
    get new_admin_camp_path

    slider = response.parsed_body.at_css('input.peer[type=checkbox] + span[role=switch]')
    expect(slider['class']).to include('peer-focus-visible:outline-brand-ink', 'peer-checked:bg-brand-ink')
  end
end
