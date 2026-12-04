# frozen_string_literal: true

require 'rails_helper'

describe 'Payment result page', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }

  before { sign_in user }

  it 'confirms a payment with its details and the next actions' do
    subscription = create(:subscription, member:, courses: [create(:course)], paid_at: Time.current, payment_method: :cash)

    get dashboard_subscription_payment_path(subscription)

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq("C'est tout bon !")
    expect(page.at_css('.alert-success').text).to include('a été traité avec succès')
    expect(page.at_css('dl').text).to include('Date du paiement')
    expect(page.at_css('a.btn-primary')['href']).to eq(dashboard_subscription_path(subscription))
    expect(page.at_css('a.btn-secondary', text: 'Retour au tableau de bord')['href']).to eq(dashboard_path)
  end

  it 'explains a failed payment and offers to retry or pay by transfer' do
    subscription = create(:subscription, member:, courses: [create(:course)])

    get dashboard_subscription_payment_path(subscription)

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq('Problème de paiement')
    expect(page.at_css('.alert-danger')).to be_present
    expect(page.at_css('a.btn-primary')['href']).to eq(new_dashboard_subscription_payment_path(subscription))
    expect(page.at_css('#payment-error-details ~ ul a.link')['href']).to eq(edit_dashboard_subscription_payment_proof_path(subscription))
    expect(page.at_css('a[href="mailto:contact@parkourparis.fr"]')).to be_present
  end
end
