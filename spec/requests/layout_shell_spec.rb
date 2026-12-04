# frozen_string_literal: true

require 'rails_helper'

describe 'Layout shell', type: :request do
  include Devise::Test::IntegrationHelpers

  let!(:platform) { create(:platform, domain: 'www.example.com') }

  it 'uses the brand font and the full-height shell that keeps the footer at the bottom' do
    get new_user_session_path

    page = response.parsed_body
    expect(page.at_css('body')['class']).to include('font-brand')
    expect(page.at_css('body > div.app-shell > main#main-content')).to be_present
    expect(page.at_css('body > div.app-shell > footer.bg-charcoal')).to be_present
  end

  it 'marks the current page in the navigation' do
    sign_in create(:user)

    get dashboard_members_path

    current = response.parsed_body.css('nav a[aria-current=page]').map { |link| link.text.strip }
    expect(current).to include('Mes membres')
  end

  it 'shows the copyright and the legal notice in the footer' do
    get new_user_session_path

    footer = response.parsed_body.at_css('body > div.app-shell > footer')
    expect(footer.text).to include("© #{Time.current.year} Parkour Paris")
    expect(footer.at_css("a[href='#{legal_mentions_path}']").text).to eq('Mentions légales et CGU')
  end
end
