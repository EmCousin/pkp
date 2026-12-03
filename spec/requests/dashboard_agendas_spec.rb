# frozen_string_literal: true

require 'rails_helper'

# rubocop:disable-next Rails/Pluck, Metrics/BlockLength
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
    response.parsed_body.css('li a').count { |card| card.text.include?(label) }
  end

  def agenda_at(date = today, **params, &)
    travel_to(date) { get dashboard_agenda_path(**params) }
    yield if block_given?
  end

  before { sign_in user }

  it 'shows each course card’s assigned spot and omits it for cancelled or unassigned dates' do
    subscribe(member, wednesday_course)
    platform = member.platform
    spots = %w[Bercy Austerlitz].map { |name| create(:training_spot, platform:, name:) }
    create(:training_spot_plan, platform:, courses: [wednesday_course],
                                starts_on: Date.new(2026, 12, 7), ordered_spot_ids: spots.map(&:id))
    create(:course_unavailability_period, platform:, courses: [wednesday_course],
                                          starts_on: Date.new(2026, 12, 23), ends_on: Date.new(2026, 12, 23))

    agenda_at

    cards = response.parsed_body.css('td li a')
    expect(cards.map { |card| card.text.scan(/Bercy|Austerlitz/) }).to eq([[], ['Bercy'], ['Austerlitz'], [], []])
    expect(cards[3].text).to include('Annulé')
  end

  it 'orders same-day entries with all-day camps first and untimed courses last' do
    later = create(:course, category:, weekday: :mercredi, title: 'Ado B (16:00 - 17:15)')
    earlier = create(:course, category:, weekday: :mercredi, title: 'Kidz (9h30 - 10h45)')
    untimed = create(:course, category:, weekday: :mercredi, title: 'Ados sans horaire')
    annual = subscribe(member, later)
    subscribe(create(:member, user:), earlier)
    subscribe(create(:member, user:), untimed)
    camp = create(:camp, title: 'Stage du mercredi', starts_at: today.to_date, ends_at: today.to_date)
    register_camp(member, camp, parent: annual)

    agenda_at

    day = response.parsed_body.at_css('time[datetime="2026-12-02"]').parent
    expect(day.css('li a > span:first-child').map(&:text)).to eq([camp.title, earlier.title, later.title, untimed.title])
  end

  it 'requires authentication' do
    sign_out user

    get dashboard_agenda_path

    expect(response).to have_http_status(:found)
  end

  it 'shows an empty page without registrations' do
    travel_to(today) { get dashboard_agenda_path }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Aucun cours ni stage ce mois-ci.')
  end

  it 'lists the weekly courses of the current month chronologically' do
    thursday_course = create(:course, category:, title: 'Adultes jeudi 20h', weekday: :jeudi)
    subscribe(member, wednesday_course, thursday_course)

    travel_to(today) { get dashboard_agenda_path }

    expect(occurrences('Adultes mercredi 19h')).to eq(5) # Dec 2, 9, 16, 23, 30
    expect(occurrences('Adultes jeudi 20h')).to eq(5) # Dec 3, 10, 17, 24, 31
    expect(response.body).to include('mercredi 2 décembre', 'jeudi 31 décembre')
    expect(response.parsed_body.css('time').map { |time| time['datetime'] }).to all(start_with('2026-12'))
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

  it 'attributes entries to each member for individual and family accounts' do
    subscribe(member, wednesday_course)

    travel_to(today) { get dashboard_agenda_path }
    expect(response.parsed_body.at_css('[role="tooltip"]').text.strip).to eq('Clarence Asselin')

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
      agenda_at(Time.zone.local(2027, 8, 25, 12), month: '2027-09')

      expect(response.body.scan('mercredi 1 septembre').size).to eq(1)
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

  describe 'month navigation' do
    it 'links to the previous, current and next month' do
      agenda_at(today, month: '2026-10')

      expect(response.parsed_body.at_css('h2#agenda-period').text.strip).to eq('octobre 2026')
      links = response.parsed_body.css('nav[aria-label="Navigation par mois"] a').to_h { |link| [link.text, link['href']] }
      expect(links).to eq('Mois précédent' => '/dashboard/agenda?month=2026-09',
                          'Mois en cours' => '/dashboard/agenda',
                          'Mois suivant' => '/dashboard/agenda?month=2026-11')
    end

    it 'hides the current month link on the current month' do
      agenda_at

      expect(response.body).not_to include('Mois en cours')
      expect(response.body).to include('month=2026-11', 'month=2027-01')
    end

    it 'navigates empty past and future months without error' do
      agenda_at(today, month: '1999-03')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Aucun cours ni stage ce mois-ci.')

      agenda_at(today, month: '2040-12')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Aucun cours ni stage ce mois-ci.')
    end

    it 'falls back to the current month for an invalid month' do
      agenda_at(today, month: 'nonsense')

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css('h2#agenda-period').text.strip).to eq('décembre 2026')
    end

    it 'shows past months from current registrations with a reconstruction notice' do
      subscribe(member, wednesday_course)

      agenda_at(today, month: '2026-11')

      expect(occurrences('Adultes mercredi 19h')).to eq(4) # Nov 4, 11, 18, 25
      expect(response.body).to include('reconstituées à partir des inscriptions actuelles')
    end

    it 'shows future months' do
      subscribe(member, wednesday_course)

      agenda_at(today, month: '2027-03')

      expect(occurrences('Adultes mercredi 19h')).to eq(5) # Mar 3, 10, 17, 24, 31
    end

    it 'keeps past dates of a now inactive course but not its upcoming ones' do
      inactive = create(:course, category:, title: 'Cours inactif', weekday: :mercredi, active: false)
      subscribe(member, inactive)

      agenda_at
      expect(occurrences('Cours inactif')).to eq(0)

      agenda_at(today, month: '2026-11')
      expect(occurrences('Cours inactif')).to eq(4)
    end

    it 'places camps spanning two months in both of them' do
      camp = create(:camp, title: 'Stage à cheval', starts_at: Date.new(2026, 11, 30), ends_at: Date.new(2026, 12, 2))
      register_camp(member, camp)

      agenda_at(today, month: '2026-11')
      expect(occurrences('Stage à cheval')).to eq(1)
      agenda_at(today, month: '2026-12')
      expect(occurrences('Stage à cheval')).to eq(2)
    end
  end

  describe 'grouping' do
    let(:child) { create(:member, user:, first_name: 'Mika', last_name: 'Dupont') }

    it 'merges members of the same course occurrence into one clickable card' do
      subscribe(member, wednesday_course)
      subscribe(child, wednesday_course)

      agenda_at

      cards = response.parsed_body.css('li a').select { |card| card.text.include?('Adultes mercredi 19h') }
      expect(cards.size).to eq(5)
      expect(cards.first.text).to include('Clarence Asselin', 'Mika Dupont')
      expect(cards.first.text).not_to include('Détails')
      expect(cards.first['href']).to eq(dashboard_agenda_entry_path(date: '2026-12-02', kind: 'course',
                                                                    source_id: wednesday_course.id, month: '2026-12'))
    end

    it 'does not merge distinct courses sharing a title' do
      twin = create(:course, category:, title: wednesday_course.title, weekday: :mercredi)
      subscribe(member, wednesday_course)
      subscribe(child, twin)

      agenda_at

      expect(occurrences('Adultes mercredi 19h')).to eq(10)
    end

    it 'merges members of the same camp and counts a member once' do
      camp = create(:camp, title: 'Stage commun', starts_at: Date.new(2026, 12, 20), ends_at: Date.new(2026, 12, 21))
      annual = subscribe(member, wednesday_course)
      register_camp(member, camp, parent: annual)
      register_camp(child, camp)
      CampsSubscription.new(camp:, subscription: annual).save!(validate: false)

      agenda_at

      cards = response.parsed_body.css('li a').select { |card| card.text.include?('Stage commun') }
      expect(cards.size).to eq(2) # Dec 20 and Dec 21
      expect(cards.first.css('.sr-only').map(&:text)).to contain_exactly('Clarence Asselin', 'Mika Dupont')
    end

    it 'exposes member names through a tooltip and screen reader text' do
      subscribe(member, wednesday_course)
      subscribe(child, wednesday_course)

      agenda_at

      card = response.parsed_body.at_css('td li a')
      expect(card.at_css('[role="tooltip"]').text).to include('Clarence Asselin', 'Mika Dupont')
      expect(card.css('.sr-only').map(&:text)).to contain_exactly('Clarence Asselin', 'Mika Dupont')
    end
  end

  describe 'entry details' do
    let(:child) { create(:member, user:, first_name: 'Mika', last_name: 'Dupont') }

    def entry_path(date, kind, source, **params)
      dashboard_agenda_entry_path(date:, kind:, source_id: source.id, **params)
    end

    it 'shows the date, members and a link back to the selected month' do
      wednesday_course.update!(description: 'Salle du fond')
      subscribe(member, wednesday_course)
      subscribe(child, wednesday_course)

      travel_to(today) { get entry_path('2026-12-09', 'course', wednesday_course, month: '2026-12') }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Adultes mercredi 19h', 'mercredi 9 décembre 2026', 'Salle du fond',
                                       'Clarence Asselin', 'Mika Dupont')
      back = response.parsed_body.at_css('a[href^="/dashboard/agenda?"]')
      expect(back['href']).to eq('/dashboard/agenda?month=2026-12')
    end

    it 'defaults the back link to the month of the date' do
      subscribe(member, wednesday_course)

      travel_to(today) { get entry_path('2026-11-11', 'course', wednesday_course) }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css('a[href="/dashboard/agenda?month=2026-11"]')).to be_present
      expect(response.body).to include('reconstituées à partir des inscriptions actuelles')
    end

    it 'shows the spot for the selected week and links to its exact coordinates' do
      subscribe(member, wednesday_course)
      platform = member.platform
      bercy = create(:training_spot, platform:, name: 'Bercy')
      olympiades = create(:training_spot, platform:, name: 'Olympiades', latitude: '48.8261972', longitude: '2.3650053')
      create(:training_spot_plan, platform:, courses: [wednesday_course], starts_on: Date.new(2026, 12, 7),
                                  ordered_spot_ids: [bercy.id, olympiades.id])

      travel_to(today) { get entry_path('2026-12-16', 'course', wednesday_course) }

      expect(response.body).to include('Olympiades')
      expect(response.body).not_to include('Bercy')
      expect(response.parsed_body.at_css('a[href*="maps/search"]')['href']).to include('48.8261972%2C2.3650053')
    end

    it 'shows a cancelled occurrence as cancelled' do
      subscribe(member, wednesday_course)
      create(:course_unavailability_period, platform: member.platform, courses: [wednesday_course],
                                            starts_on: Date.new(2026, 12, 9), ends_on: Date.new(2026, 12, 9))

      travel_to(today) { get entry_path('2026-12-09', 'course', wednesday_course) }

      expect(response.body).to include('Annulé')
    end

    it 'shows a camp with its date range' do
      camp = create(:camp, title: 'Stage de Noël', starts_at: Date.new(2026, 12, 20), ends_at: Date.new(2026, 12, 24))
      register_camp(member, camp)

      travel_to(today) { get entry_path('2026-12-20', 'camp', camp) }

      expect(response.body).to include('Stage de Noël', 'Du 20 décembre 2026 au 24 décembre 2026')
    end

    context 'when the entry is not part of the member projection' do
      let(:other_platform) { create(:platform) }
      let(:other_course) do
        create(:course, category: create(:category, platform: other_platform, title: 'Autre catégorie'), weekday: :mercredi)
      end

      before do
        subscribe(member, wednesday_course)
        subscribe(create(:member, user:, platform: other_platform), other_course)
      end

      it 'returns 404 for a course of another platform' do
        travel_to(today) { get entry_path('2026-12-09', 'course', other_course) }

        expect(response).to have_http_status(:not_found)
      end

      it 'returns 404 for a date the course does not run' do
        travel_to(today) { get entry_path('2026-12-10', 'course', wednesday_course) }

        expect(response).to have_http_status(:not_found)
      end

      it 'returns 404 for an invalid date' do
        travel_to(today) { get entry_path('2026-02-30', 'course', wednesday_course) }

        expect(response).to have_http_status(:not_found)
      end

      it 'returns 404 for the wrong kind' do
        travel_to(today) { get entry_path('2026-12-09', 'camp', wednesday_course) }

        expect(response).to have_http_status(:not_found)
      end
    end

    it 'does not leak a course of another account' do
      subscribe(create(:member, first_name: 'Stranger'), wednesday_course)

      travel_to(today) { get entry_path('2026-12-09', 'course', wednesday_course) }

      expect(response).to have_http_status(:not_found)
    end

    it 'requires authentication' do
      sign_out user

      get entry_path('2026-12-09', 'course', wednesday_course)

      expect(response).to have_http_status(:found)
    end
  end

  it 'links to the agenda from the dashboard' do
    get dashboard_path

    expect(response.body).to include(dashboard_agenda_path)
  end
end
