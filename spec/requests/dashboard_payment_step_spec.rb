# frozen_string_literal: true

require 'rails_helper'

describe 'Payment step', type: :request do
  include ActiveSupport::Testing::TimeHelpers
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }
  let(:course) { create(:course, category: create(:category, title: 'Adulte')) }
  let(:subscription) { create(:subscription, member:, courses: [course], terms_accepted_at: Time.current) }

  before do
    travel_to Time.zone.local(Subscription.current_year, 9, 1, 9, 0, 0)
    allow(Rails.application.credentials).to receive(:stripe).and_return(public_key: 'pk_test')
    allow(Stripe::PaymentIntent).to receive(:create).and_return(Struct.new(:id, :client_secret).new('pi_test', 'pi_test_secret'))
    sign_in user
  end

  it 'shows the card payment as the fourth step, with a transfer fallback without JavaScript' do
    get new_dashboard_subscription_payment_path(subscription)

    page = response.parsed_body
    expect(response).to have_http_status(:ok)
    expect(page.text).to include('Étape 4 sur 4 · Paiement')
    expect(page.at_css('nav a[aria-current=page]').text).to eq('Payer par carte bancaire')
    expect(page.at_css('form[data-stripe-target=form]')).to be_present
    expect(page.at_css('noscript').inner_html).to include(edit_dashboard_subscription_payment_proof_path(subscription))
  end

  it 'shows the transfer details and the proof upload on the same step' do
    get edit_dashboard_subscription_payment_proof_path(subscription)

    page = response.parsed_body
    expect(response).to have_http_status(:ok)
    expect(page.text).to include('Étape 4 sur 4 · Paiement', 'IBAN')
    expect(page.at_css('nav a[aria-current=page]').text).to eq('Joindre un justificatif')
    expect(page.at_css('label[for=subscription_payment_proof]')).to be_present
    expect(page.at_css('input#subscription_payment_proof[required]')).to be_present
    expect(page.at_css('form[action$="/payment_proof"] input[type=submit]')['value']).to eq('Continuer')
  end
end
