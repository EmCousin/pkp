# frozen_string_literal: true

require 'rails_helper'

describe 'Terms step', type: :request do
  include ActiveSupport::Testing::TimeHelpers
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }
  let(:course) { create(:course, title: 'Lundi Adulte Mixte', category: create(:category, title: 'Adulte')) }
  let(:subscription) { create(:subscription, member:, courses: [course]) }

  before do
    travel_to Time.zone.local(Subscription.current_year, 9, 1, 9, 0, 0)
    sign_in user
  end

  after { travel_back }

  it 'shows the second step with the enrollment summary' do
    get edit_dashboard_subscription_terms_path(subscription)

    page = Nokogiri::HTML(response.body)
    expect(response).to have_http_status(:ok)
    expect(page.text).to include('Étape 2 sur 4 · Conditions')
    expect(page.at_css('section.card').text).to include(member.full_name, 'Lundi Adulte Mixte')
    expect(page.at_css('label.choice input#subscription_terms_accepted[required]')).to be_present
    expect(page.at_css('form.card input[type=submit]')['value']).to eq('Continuer')
  end

  it 'asks a legal representative to accept for a minor' do
    member.update!(birthdate: 10.years.ago)

    get edit_dashboard_subscription_terms_path(subscription)

    expect(Nokogiri::HTML(response.body).text).to include("En tant que représentant légal de l'enfant :")
  end

  it 'moves to the medical certificate step once accepted' do
    patch dashboard_subscription_terms_path(subscription), params: { subscription: { terms_accepted: '1' } }

    expect(response).to redirect_to(edit_dashboard_subscription_medical_certificate_path(subscription))
    expect(subscription.reload.terms_accepted_at).to be_present
  end
end
