# frozen_string_literal: true

require 'rails_helper'

# rubocop:disable-next Metrics/BlockLength
describe 'Dashboard agenda', type: :request do
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, phone_number: '+33612345678') }
  let(:member) { create(:member, user:, first_name: 'Clarence', last_name: 'Asselin') }
  let(:category) { create(:category) }
  let(:wednesday_course) { create(:course, category:, title: 'Adultes mercredi 19h', weekday: :mercredi) }
  let(:today) { Time.zone.local(2026, 12, 2, 12) }

  def subscribe(member, *courses, status: :confirmed, year: Subscription.current_year)
    courses.map(&:category).uniq.each do |course_category|
      create(:pricing, category: course_category) unless course_category.current_pricing
    end
    create(:subscription, member:, courses:, status:, year:)
  end

  def register_camp(member, camp, parent: nil, status: :confirmed)
    registration = build(:camp_registration, member:, year: camp.year, status:, parent_subscription: parent)
    registration.build_camps_subscription(camp:)
    registration.save!(validate: false)
    registration
  end

  def occurrences(label)
    response.body.scan(label).size
  end

  before { sign_in user }

  it 'requires authentication' do
    sign_out user

    get dashboard_agenda_path

    expect(response).to have_http_status(:found)
  end

  it 'shows an empty page without registrations' do
    travel_to(today) { get dashboard_agenda_path }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Aucun cours ni stage à venir.')
  end

  it 'lists weekly courses chronologically over the next 30 days' do
    thursday_course = create(:course, category:, title: 'Adultes jeudi 20h', weekday: :jeudi)
    subscribe(member, wednesday_course, thursday_course)

    travel_to(today) { get dashboard_agenda_path }

    expect(occurrences('Adultes mercredi 19h')).to eq(5) # Dec 2, 9, 16, 23, 30
    expect(occurrences('Adultes jeudi 20h')).to eq(5) # Dec 3, 10, 17, 24, 31
    expect(response.body).to include('mercredi 2 décembre', 'jeudi 31 décembre')
    expect(response.body).not_to include('janvier')
    first_wednesday = response.body.index('mercredi 2 décembre')
    first_thursday = response.body.index('jeudi 3 décembre')
    second_wednesday = response.body.index('mercredi 9 décembre')
    expect([first_wednesday, first_thursday, second_wednesday]).to eq([first_wednesday, first_thursday, second_wednesday].sort)
    expect(response.body).not_to include('Annulé')
  end

  it 'labels occurrences covered by an unavailability period as cancelled' do
    subscribe(member, wednesday_course)
    create(:course_unavailability_period, platform: member.platform, courses: [wednesday_course],
                                          starts_on: Date.new(2026, 12, 9), ends_on: Date.new(2026, 12, 16))

    travel_to(today) { get dashboard_agenda_path }

    expect(occurrences('Annulé')).to eq(2)
    expect(response.body).to include('mercredi 9 décembre', 'mercredi 16 décembre')
  end

  it 'only shows confirmed subscriptions to active courses' do
    pending_course = create(:course, category:, title: 'Cours en attente', weekday: :mercredi)
    archived_course = create(:course, category:, title: 'Cours archivé', weekday: :mercredi)
    inactive_course = create(:course, category:, title: 'Cours inactif', weekday: :jeudi, active: false)
    subscribe(member, wednesday_course, inactive_course)
    other_member = create(:member, user:)
    subscribe(other_member, pending_course, status: :pending)
    third_member = create(:member, user:)
    subscribe(third_member, archived_course, status: :archived)

    travel_to(today) { get dashboard_agenda_path }

    expect(response.body).to include('Adultes mercredi 19h')
    expect(response.body).not_to include('Cours en attente', 'Cours archivé', 'Cours inactif')
  end

  it 'attributes entries to each member only for family accounts' do
    subscribe(member, wednesday_course)

    travel_to(today) { get dashboard_agenda_path }
    expect(response.body).not_to include('Clarence Asselin')

    child = create(:member, user:, first_name: 'Mika', last_name: 'Dupont')
    subscribe(child, create(:course, category:, title: 'Kidz samedi 10h', weekday: :samedi))

    travel_to(today) { get dashboard_agenda_path }

    expect(response.body).to include('Clarence Asselin', 'Mika Dupont', 'Kidz samedi 10h')
  end

  it 'does not show other accounts or other platforms' do
    subscribe(create(:member, first_name: 'Stranger'), create(:course, category:, title: 'Cours étranger'))
    other_platform = create(:platform)
    other_category = create(:category, platform: other_platform, title: 'Autre catégorie')
    other_member = create(:member, user:, platform: other_platform, first_name: 'Elsewhere')
    subscribe(other_member, create(:course, category: other_category, title: 'Cours autre plateforme'))
    subscribe(member, wednesday_course)

    travel_to(today) { get dashboard_agenda_path }

    expect(response.body).to include('Adultes mercredi 19h')
    expect(response.body).not_to include('Cours étranger', 'Cours autre plateforme', 'Elsewhere')
  end

  it 'shows confirmed camps with their date range, including ongoing and legacy ones' do
    standalone = create(:camp, title: 'Stage standalone', starts_at: Date.new(2026, 12, 20), ends_at: Date.new(2026, 12, 24))
    ongoing = create(:camp, title: 'Stage en cours', starts_at: Date.new(2026, 11, 30), ends_at: Date.new(2026, 12, 4),
                            active: false, open: false)
    attached = create(:camp, title: 'Stage rattaché', starts_at: Date.new(2026, 12, 10), ends_at: Date.new(2026, 12, 11))
    legacy = create(:camp, title: 'Stage historique', starts_at: Date.new(2026, 12, 15), ends_at: Date.new(2026, 12, 16))
    later = create(:camp, title: 'Stage lointain', starts_at: Date.new(2027, 1, 20), ends_at: Date.new(2027, 1, 22))
    ended = create(:camp, title: 'Stage terminé', starts_at: Date.new(2026, 11, 20), ends_at: Date.new(2026, 11, 22))
    pending = create(:camp, title: 'Stage en attente', starts_at: Date.new(2026, 12, 12), ends_at: Date.new(2026, 12, 13))
    annual = subscribe(member, wednesday_course)
    other_member = create(:member, user:, first_name: 'Mika', last_name: 'Dupont')
    register_camp(other_member, standalone)
    register_camp(other_member, ongoing)
    register_camp(member, attached, parent: annual)
    register_camp(member, later)
    register_camp(member, ended)
    register_camp(member, pending, status: :pending)
    legacy_annual = subscribe(create(:member, user:, first_name: 'Ancien', last_name: 'Élève'), wednesday_course)
    CampsSubscription.new(camp: legacy, subscription: legacy_annual).save!(validate: false)

    travel_to(today) { get dashboard_agenda_path }

    expect(response.body).to include('Stage standalone', 'Stage en cours', 'Stage rattaché', 'Stage historique')
    expect(response.body).to include('Du 20 décembre 2026 au 24 décembre 2026', 'Du 30 novembre 2026 au 4 décembre 2026')
    expect(response.body).not_to include('Stage lointain', 'Stage terminé', 'Stage en attente')
    expect(response.body.index('Stage en cours')).to be < response.body.index('Stage rattaché')
    expect(response.body.index('Stage rattaché')).to be < response.body.index('Stage standalone')
  end

  describe 'season boundaries' do
    before do
      subscribe(member, wednesday_course, year: 2026)
      other_member = create(:member, user:, first_name: 'Mika', last_name: 'Dupont')
      subscribe(other_member, wednesday_course, year: 2027)
    end

    it 'skips the summer vacation from July 12' do
      monday_course = create(:course, category:, title: 'Cours du lundi', weekday: :lundi)
      AnnualSubscription.find_by!(member:, year: 2026).update!(courses: [wednesday_course, monday_course])

      travel_to(Time.zone.local(2027, 7, 5, 12)) { get dashboard_agenda_path }

      expect(response.body).to include('lundi 5 juillet', 'mercredi 7 juillet')
      expect(occurrences('Cours du lundi')).to eq(1)
      expect(occurrences('Adultes mercredi 19h')).to eq(1)
    end

    it 'matches the season by occurrence date' do
      travel_to(Time.zone.local(2027, 8, 25, 12)) { get dashboard_agenda_path }

      expect(occurrences('mercredi 1 septembre')).to eq(1)
      expect(response.body).to include('Mika Dupont')
      expect(response.body).not_to include('Clarence Asselin')
    end
  end

  it 'includes camps ending today or starting on the last day of the agenda' do
    last_day = create(:camp, title: 'Stage du dernier jour', starts_at: Date.new(2026, 12, 31), ends_at: Date.new(2027, 1, 2))
    ending_today = create(:camp, title: 'Stage se terminant aujourd’hui', starts_at: Date.new(2026, 11, 30), ends_at: Date.new(2026, 12, 2))
    register_camp(member, last_day)
    register_camp(member, ending_today)

    travel_to(today) { get dashboard_agenda_path }

    expect(response.body).to include(last_day.title, ending_today.title)
  end

  it 'places a multi-day camp on each day it runs' do
    camp = create(:camp, title: 'Stage de trois jours', starts_at: Date.new(2026, 12, 4), ends_at: Date.new(2026, 12, 6))
    register_camp(member, camp)

    travel_to(today) { get dashboard_agenda_path }

    calendar = response.parsed_body.at_css('table[aria-labelledby="agenda-period"]')
    expect(calendar.css('th').map(&:text)).to eq(%w[lun mar mer jeu ven sam dim])
    occupied_dates = calendar.css('td').select { |cell| cell.text.include?(camp.title) }
    expect(occupied_dates.map { |cell| cell.at_css('time')['datetime'] }).to eq(%w[2026-12-04 2026-12-05 2026-12-06])
  end

  it 'links to the agenda from the dashboard' do
    get dashboard_path

    expect(response.body).to include(dashboard_agenda_path)
  end
end
