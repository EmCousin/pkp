# frozen_string_literal: true

require 'rails_helper'

describe 'Member dashboard', type: :request do
  include ActiveSupport::Testing::TimeHelpers
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }
  let(:course) { create(:course, title: 'Lundi Adulte Mixte', category: create(:category, title: 'Adulte')) }

  before do
    travel_to Time.zone.local(Subscription.current_year, 9, 1, 9, 0, 0)
    sign_in user
  end

  def requirement(page, label)
    page.css('article li').find { |row| row.at_css('p.font-medium')&.text == label }
  end

  it 'invites a member without an enrollment to choose courses' do
    get dashboard_path

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq('Bienvenue !')
    expect(page.at_css("a.btn-primary[href='#{new_dashboard_subscription_path}']")).to be_present
  end

  it 'shows each missing requirement with the action that completes it' do
    subscription = create(:subscription, member:, courses: [course])

    get dashboard_path

    page = response.parsed_body
    expect(requirement(page, "Conditions d'inscription").at_css('a')['href'])
      .to eq(edit_dashboard_subscription_terms_path(subscription))
    expect(requirement(page, 'Certificat médical').at_css('a')['href'])
      .to eq(edit_dashboard_subscription_medical_certificate_path(subscription))
    expect(requirement(page, 'Cotisation').at_css('a')['href'])
      .to eq(new_dashboard_subscription_payment_path(subscription))
    expect(page.css('article a.btn-primary').map(&:text)).to eq(['Accepter les conditions'])
    expect(page.at_css('article details summary').text).to eq('Voir le cours')
    expect(page.at_css('article details').text).to include('Lundi Adulte Mixte')
  end

  it 'marks completed requirements as done' do
    create(:subscription, member:, courses: [course], terms_accepted_at: Time.current, paid_at: Time.current, payment_method: :cash)

    get dashboard_path

    page = response.parsed_body
    expect(requirement(page, "Conditions d'inscription").at_css('.badge-success').text).to eq('Fait')
    expect(requirement(page, 'Cotisation').at_css('.badge-success').text).to eq('Fait')
  end

  it 'opens the completion instructions without JavaScript' do
    create(:subscription, member:, courses: [course])

    get dashboard_path

    page = response.parsed_body
    expect(page.at_css('details summary', text: 'Comment compléter mon dossier')).to be_present
    expect(response.body).not_to include('onclick')
  end
end
