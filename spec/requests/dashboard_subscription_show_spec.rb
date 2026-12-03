# frozen_string_literal: true

require 'rails_helper'

describe 'Subscription details page', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }
  let(:course) { create(:course, title: 'Lundi Adulte Mixte', category: create(:category, title: 'Adulte')) }
  let(:subscription) { create(:subscription, member:, courses: [course]) }

  before { sign_in user }

  it 'shows the enrollment summary with the member details open and the QR code' do
    get dashboard_subscription_path(subscription)

    page = response.parsed_body
    expect(response).to have_http_status(:ok)
    expect(page.at_css('h1').text).to eq("Détails de l'inscription")
    expect(page.at_css('section.card').text).to include(member.full_name, 'Lundi Adulte Mixte')
    expect(page.at_css('section.card details').key?('open')).to be(true)
    expect(page.at_css('#qr-code-title + p + div svg')['viewbox']).to be_present
  end

  it "returns not found for another user's subscription" do
    other = create(:subscription, courses: [course])

    get dashboard_subscription_path(other)

    expect(response).to have_http_status(:not_found)
  end
end
