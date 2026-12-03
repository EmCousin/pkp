# frozen_string_literal: true

require 'rails_helper'

describe 'Annual subscription form', type: :request do
  include ActiveSupport::Testing::TimeHelpers
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let!(:member) { create(:member, user:) }
  let(:category) { create(:category, title: 'Adulte') }
  # The dashboard redirects when the platform has no available course at all.
  let!(:kidz_course) { create(:course, category: create(:category, :kidz)) }

  before do
    travel_to Time.zone.local(Subscription.current_year, 9, 1, 9, 0, 0)
    sign_in user
  end

  after { travel_back }

  def submit_form(subscription_params)
    post dashboard_subscriptions_path, params: { subscription: { member_id: member.id }.merge(subscription_params) }
  end

  it 'opens on the first of four steps with the member choice' do
    get new_dashboard_subscription_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Étape 1 sur 4 · Cours')
    expect(response.body).to include('Choisissez vos cours')
    expect(response.body).to include('id="subscription_member_id"')
    expect(response.body).not_to include('id="subscription_category_id"')
  end

  it 'asks for the course type once a member is chosen' do
    category

    submit_form({})

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('id="subscription_category_id"')
    expect(response.body).not_to include('class="choice-list"')
  end

  it 'lists the courses of the chosen type and marks full ones' do
    open_course = create(:course, category:, title: 'Lundi Adulte Mixte')
    full_course = create(:course, category:, title: 'Mardi Adulte Mixte', capacity: 1)
    create(:subscription, courses: [full_course], year: Subscription.current_year)

    submit_form(category_id: category.id)

    page = Nokogiri::HTML(response.body)
    open_choice = page.at_css("label[for=subscription_course_ids_#{open_course.id}]")
    full_choice = page.at_css("label[for=subscription_course_ids_#{full_course.id}]")
    expect(open_choice.at_css('input').key?('disabled')).to be(false)
    expect(open_choice.at_css('.badge')).to be_nil
    expect(full_choice.at_css('input').key?('disabled')).to be(true)
    expect(full_choice.at_css('.badge-danger').text).to eq('Complet')
  end

  it 'waits until the member has seen the courses before asking for one' do
    create(:course, category:)

    submit_form(category_id: category.id)
    expect(Nokogiri::HTML(response.body).at_css('.field-error')).to be_nil

    submit_form(category_id: category.id, course_ids: [''])
    expect(Nokogiri::HTML(response.body).at_css('.field-error')).to be_present
  end

  it 'explains when the chosen type has no course left' do
    submit_form(category_id: category.id)

    alert = Nokogiri::HTML(response.body).at_css('.alert-warning')
    expect(alert.text.squish).to eq("Aucun cours disponible Désolé, il n'y a plus de cours Adulte disponibles.")
  end

  it 'moves to the terms step once courses are chosen' do
    course = create(:course, category:)

    submit_form(category_id: category.id, course_ids: [course.id])

    subscription = member.subscriptions.last
    expect(response).to redirect_to(edit_dashboard_subscription_terms_path(subscription))
  end
end
