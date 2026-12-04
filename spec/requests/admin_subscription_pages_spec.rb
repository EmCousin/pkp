# frozen_string_literal: true

require 'rails_helper'

describe 'Admin subscription pages', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:course) { create(:course, title: 'Lundi Adulte') }
  let(:member) { create(:member, first_name: 'Jane', last_name: 'Doe') }
  let!(:subscription) { create(:subscription, member:, courses: [course], terms_accepted_at: Time.current) }

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  it 'lists each subscription as a card with its status and requirement badges' do
    get admin_subscriptions_path

    page = response.parsed_body
    expect(page.at_css('main header a.btn-primary')['href']).to eq(new_admin_subscription_path)
    row = page.at_css("turbo-frame#row_subscription_#{subscription.id}.card")
    expect(row.text).to include('Jane Doe', 'Lundi Adulte')
    expect(row.at_css('.badge-warning').text).to eq(Subscription.human_attribute_name(:pending))
    expect(row.css('ul .badge-success').map(&:text)).to include('Accepté')
    expect(row.css('ul .badge-danger').map(&:text)).to include('Non payé')
  end

  it 'labels every filter and keeps them in a GET form' do
    get admin_subscriptions_path

    form = response.parsed_body.at_css('section[aria-labelledby=subscription-filters] form')
    expect(form['method']).to eq('get')
    %w[filter_status filter_year filter_level course_ids filter_camp_id filter_discovery_session_id].each do |id|
      expect(form.at_css("label[for=#{id}] ~ ##{id}.input")).to be_present
    end
  end

  it 'shows the requirements, the member details and the next actions on the subscription page' do
    get admin_subscription_path(subscription)

    page = response.parsed_body
    expect(page.at_css('h1').text).to eq("##{subscription.id} · Jane Doe")
    requirements = page.at_css('section[aria-labelledby=subscription-requirements]')
    expect(requirements.css('.badge-success').map(&:text)).to include('Accepté')
    expect(requirements.css('.badge-danger').map(&:text)).to include('Non payé')
    expect(page.at_css('section[aria-labelledby=subscription-member-details] dl').text).to include(member.contact_name)
    expect(page.at_css('a.btn-primary', text: 'Modifier')['href']).to eq(edit_admin_subscription_path(subscription))
  end

  it 'offers the courses as a checkbox list on the form' do
    get edit_admin_subscription_path(subscription)

    page = response.parsed_body
    expect(page.css('.choice-list label.choice input.checkbox[type=checkbox]')).not_to be_empty
    expect(page.at_css('input.btn-primary[type=submit]')['value']).to eq('Sauvegarder')
  end
end
