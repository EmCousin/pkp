# frozen_string_literal: true

require 'rails_helper'

describe 'Camp and discovery session pages', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let!(:member) { create(:member, user:, first_name: 'Jane', last_name: 'Doe') }

  before { sign_in user }

  describe 'camps' do
    let!(:camp) { create(:camp, title: 'Stage de printemps', price: 90, external_price: 140, active: false, visible_to_externals: true, open: false, open_to_externals: true) }

    it 'lists camps as cards with their audience and a link to the details' do
      get dashboard_camps_path

      card = response.parsed_body.at_css('ul li.card')
      expect(card.at_css('h2').text).to eq('Stage de printemps')
      expect(card.at_css('.badge').text).to eq('Réservé aux externes')
      expect(card.at_css('a.btn')['href']).to eq(dashboard_camp_path(camp))
    end

    it 'shows the camp cover picture on its card' do
      camp.cover_picture.attach(io: Rails.root.join('spec/support/file_examples/avatar.jpg').open, filename: 'cover.jpg')

      get dashboard_camps_path

      expect(response.parsed_body.at_css('ul li.card > img')['src']).to include('cover.jpg')
    end

    it 'keeps a placeholder in place of a missing cover picture' do
      get dashboard_camps_path

      card = response.parsed_body.at_css('ul li.card')
      expect(card.at_css('> img')).to be_nil
      expect(card.at_css('> div[aria-hidden=true] svg')).to be_present
    end

    it 'offers the only eligible member as the primary action' do
      get dashboard_camp_path(camp)

      page = response.parsed_body
      expect(page.at_css('h1').text).to eq('Stage de printemps')
      button = page.at_css('#camp-registration ~ ul button.btn-primary')
      expect(button.text.squish).to eq("S'inscrire avec Jane Doe Tarif externe - 140,00 €")
    end
  end

  describe 'discovery sessions' do
    let(:category) { create(:category, title: 'Découverte adultes') }
    let(:course) { create(:course, :discoverable, category:, title: 'Samedi matin') }

    it 'marks the chosen category and course and shows the date form' do
      get dashboard_discovery_sessions_path(category_id: category.id, course_id: course.id)

      page = response.parsed_body
      expect(page.at_css('a[aria-current=true]', text: 'Découverte adultes')).to be_present
      expect(page.at_css('a[aria-current=true]', text: 'Samedi matin')).to be_present
      expect(page.at_css('label[for=occurs_on] + select#occurs_on.input')).to be_present
      expect(page.css('.btn-primary').map { |button| button['value'] }).to eq(['Continuer'])
    end

    it 'shows the session with a button to register the eligible member' do
      discovery_session = create(:discovery_session, course:, price: 25)

      get dashboard_discovery_session_path(discovery_session)

      page = response.parsed_body
      expect(page.at_css('h1').text).to eq('Samedi matin')
      expect(page.at_css('.page-lead').text).to start_with('25,00 €')
      expect(page.at_css('#discovery-registration ~ ul .btn-primary')['value']).to eq("S'inscrire avec Jane Doe")
    end
  end
end
