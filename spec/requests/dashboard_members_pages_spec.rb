# frozen_string_literal: true

require 'rails_helper'

describe 'Member pages', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }

  before { sign_in user }

  it 'invites a user without members to add one' do
    get dashboard_members_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq('Mes membres')
    expect(page.at_css("a.btn-primary[href^='#{new_dashboard_member_path}']").text).to eq('Ajouter un membre')
  end

  it 'lists members with links to their profile and form' do
    member = create(:member, user:, first_name: 'Jane', last_name: 'Doe')

    get dashboard_members_path

    item = response.parsed_body.at_css('ul li.card')
    expect(item.at_css('h2').text).to eq('Jane Doe')
    expect(item.css('a.link').pluck('href')).to eq([dashboard_member_path(member), edit_dashboard_member_path(member)])
  end

  it 'shows the profile with the emergency contact and the deletion card' do
    member = create(:member, user:, contact_name: 'John Doe', agreed_to_advertising_right: true)

    get dashboard_member_path(member)

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq(member.full_name)
    expect(page.at_css('dl').text).to include('John Doe')
    expect(page.at_css('dl .badge-success').text).to eq('Oui')
    expect(page.at_css('section[aria-labelledby=destroy-member-title] .btn-danger')).to be_present
  end

  it 'renders the member form with a visible photo field and a checkbox for image rights' do
    get new_dashboard_member_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq('Ajouter un·e élève')
    %w[first_name last_name birthdate contact_name contact_phone_number contact_relationship].each do |field|
      expect(page.at_css("label[for=member_#{field}] + #member_#{field}.input")).to be_present
    end
    avatar = page.at_css('input#member_avatar[type=file]')
    expect(avatar['class']).not_to include('hidden', 'sr-only')
    expect(page.at_css('label[for=member_avatar]')).to be_present
    expect(page.at_css('label.choice input#member_agreed_to_advertising_right[type=checkbox]')).to be_present
    expect(page.css('.btn-primary').map { |button| button['value'] }).to eq(['Sauvegarder'])
  end

  it 'shows field errors when the form is invalid' do
    post dashboard_members_path, params: { member: { first_name: '' } }

    page = response.parsed_body
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css('#member_first_name').ancestors('.field').first.at_css('ul.field-error')).to be_present
  end
end
