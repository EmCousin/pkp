# frozen_string_literal: true

require 'rails_helper'

describe 'Admin course unavailability periods', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let!(:course) { create(:course, :discoverable, category: create(:category, platform:)) }

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  it 'renders required date inputs with the standard admin field styling' do
    get new_admin_course_unavailability_period_path

    inputs = response.parsed_body.css('input[type="date"]')
    expect(inputs.pluck('name')).to contain_exactly(
      'course_unavailability_period[starts_on]', 'course_unavailability_period[ends_on]'
    )
    inputs.each do |input|
      expect(input['required']).not_to be_nil
      expect(input['class'].split).to include(
        'border', 'px-3', 'py-2', 'shadow-sm', 'focus:ring-slate-800', 'focus:border-slate-800'
      )
    end
  end

  it 'uses the standard course page heading and explains the restrictions on each page' do
    period = create(:course_unavailability_period, platform:, courses: [course])
    paths = [admin_course_unavailability_periods_path, new_admin_course_unavailability_period_path,
             edit_admin_course_unavailability_period_path(period), admin_course_unavailability_period_path(period)]

    paths.each do |path|
      get path

      headings = response.parsed_body.css('h1')
      expect(headings.size).to eq(1)
      expect(headings.first['class'].split).to include('text-center', 'text-amber-500', 'mb-4')
      expect(response.parsed_body.text).to include(
        'du premier au dernier jour inclus',
        'Les séances, inscriptions et feuilles de présence déjà créées sont conservées.'
      )
    end
  end

  it 'aligns course checkboxes with their labels and explains the selection' do
    get new_admin_course_unavailability_period_path

    fieldset = response.parsed_body.at_css('fieldset')
    expect(fieldset['aria-describedby']).to eq('period-courses-hint')
    expect(fieldset.text).to include('Cochez au moins un cours.')
    checkbox = fieldset.at_css('label input[data-course-selection-target="course"]')
    expect(checkbox['class'].split).to include('mt-1', 'h-4', 'w-4', 'shrink-0')
    expect(checkbox.parent.at_css('span.block.font-medium').text).to eq(course.title)
    expect(response.parsed_body.at_css('#period-dates-hint').text).to include('Pour une seule journée')
  end

  it 'lists affected courses as links to their admin pages' do
    other_course = create(:course, category: course.category, title: 'Another course')
    period = create(:course_unavailability_period, platform:, courses: [course, other_course])

    get admin_course_unavailability_period_path(period)

    links = response.parsed_body.css('dd ul li a')
    expect(links.pluck('href')).to contain_exactly(admin_course_path(course), admin_course_path(other_course))
    expect(links.map(&:text)).to contain_exactly(course.title, other_course.title)
  end

  it 'renders button-styled navigation and a delete form on the details page' do
    period = create(:course_unavailability_period, platform:, courses: [course])

    get admin_course_unavailability_period_path(period)

    [admin_course_unavailability_periods_path, edit_admin_course_unavailability_period_path(period)].each do |path|
      link = response.parsed_body.at_css("a.inline-flex[href='#{path}']")
      expect(link['class'].split).to include('border', 'rounded-md', 'px-3', 'py-1.5')
    end
    form = response.parsed_body.at_css("form[action='#{admin_course_unavailability_period_path(period)}']")
    expect(form['method']).to eq('post')
    expect(form.at_css('input[name="_method"]')['value']).to eq('delete')
    expect(form.at_css('input[type="submit"]')['class'].split).to include('border-red-600', 'rounded-md')
  end

  it 'lists linked courses and button-styled actions in each overview card' do
    other_course = create(:course, category: course.category, title: 'Another course')
    period = create(:course_unavailability_period, platform:, courses: [course, other_course])

    get admin_course_unavailability_periods_path

    card = response.parsed_body.at_css('article')
    expect(card.css('ul li a').pluck('href')).to contain_exactly(
      admin_course_path(course), admin_course_path(other_course)
    )
    expect(card.css('ul li a').map(&:text)).to contain_exactly(course.title, other_course.title)
    expect(card.at_css('h2 a')['href']).to eq(admin_course_unavailability_period_path(period))
    edit_link = card.at_css("a[href='#{edit_admin_course_unavailability_period_path(period)}']")
    expect(edit_link['class'].split).to include('border-yellow-600', 'rounded-md', 'px-3', 'py-1.5')
    form = card.at_css("form[action='#{admin_course_unavailability_period_path(period)}']")
    expect(form['method']).to eq('post')
    expect(form.at_css('input[name="_method"]')['value']).to eq('delete')
    expect(form.at_css('input[type="submit"]')['class'].split).to include('border-red-600', 'rounded-md')
  end

  it 'creates, displays, updates, and deletes a period' do
    get new_admin_course_unavailability_period_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('type="date"', course.title)

    expect do
      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2026-12-21',
          ends_on: '2027-01-04',
          course_ids: [course.id]
        }
      }
    end.to change(CourseUnavailabilityPeriod, :count).by(1)

    period = CourseUnavailabilityPeriod.last
    expect(response).to redirect_to(admin_course_unavailability_period_path(period))

    get admin_course_unavailability_period_path(period)
    expect(response.body).to include(course.title)

    patch admin_course_unavailability_period_path(period), params: {
      course_unavailability_period: {
        starts_on: '2026-12-22',
        ends_on: '2027-01-05',
        course_ids: [course.id]
      }
    }
    expect(response).to redirect_to(admin_course_unavailability_period_path(period))
    expect(period.reload).to have_attributes(starts_on: Date.new(2026, 12, 22), ends_on: Date.new(2027, 1, 5))

    expect do
      delete admin_course_unavailability_period_path(period)
    end.to change(CourseUnavailabilityPeriod, :count).by(-1)
  end

  it 'renders validation errors without JavaScript' do
    post admin_course_unavailability_periods_path, params: {
      course_unavailability_period: {
        starts_on: '2027-01-05',
        ends_on: '2027-01-04',
        course_ids: []
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include('Date de fin', 'Cours concernés')
  end

  context 'in English' do
    around { |example| I18n.with_locale(:en) { example.run } }

    it 'renders the complete admin flow' do
      get admin_course_unavailability_periods_path
      expect(response.parsed_body.text).to include(
        'Course unavailability',
        'Record dates without classes, such as holidays or a venue closure.',
        'New period',
        'Unavailability periods'
      )

      get new_admin_course_unavailability_period_path
      expect(response.parsed_body.text).to include('New unavailability period', 'Start date', 'End date', 'Courses', 'Cancel')
      expect(response.parsed_body.css('input[type="submit"]').map { |input| input['value'] }).to include('Save')

      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2027-01-05',
          ends_on: '2027-01-04',
          course_ids: []
        }
      }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.text).to include('Course unavailability period', 'End date', 'Courses')

      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2026-12-21',
          ends_on: '2027-01-04',
          course_ids: [course.id]
        }
      }
      period = CourseUnavailabilityPeriod.last
      follow_redirect!
      expect(response.parsed_body.text).to include('Course unavailability period created', 'Unavailability period', 'Start date', 'End date', 'Courses')

      get admin_course_unavailability_periods_path
      expect(response.parsed_body.text).to include('21 December 2026 to 04 January 2027', 'Edit')
      expect(response.parsed_body.css('input[type="submit"]').map { |input| input['value'] }).to include('Delete')

      get edit_admin_course_unavailability_period_path(period)
      expect(response.parsed_body.text).to include('Edit unavailability period')

      patch admin_course_unavailability_period_path(period), params: {
        course_unavailability_period: {
          starts_on: '2026-12-22',
          ends_on: '2027-01-05',
          course_ids: [course.id]
        }
      }
      follow_redirect!
      expect(response.parsed_body.text).to include('Course unavailability period updated')

      delete admin_course_unavailability_period_path(period)
      follow_redirect!
      expect(response.parsed_body.text).to include('Course unavailability period deleted', 'No unavailability periods.')
    end
  end

  it 'rejects a forged course from another platform' do
    other_platform = create(:platform, name: 'Other platform')
    other_course = create(:course, title: 'Other course', category: create(:category, platform: other_platform, title: 'Other category'))

    expect do
      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2026-12-21',
          ends_on: '2027-01-04',
          course_ids: [other_course.id]
        }
      }
    end.not_to change(CourseUnavailabilityPeriod, :count)

    expect(response).to have_http_status(:unprocessable_content)
  end

  it 'does not replace courses with a forged course from another platform' do
    period = create(:course_unavailability_period, platform:, courses: [course])
    other_platform = create(:platform, name: 'Other platform')
    other_course = create(:course, category: create(:category, platform: other_platform, title: 'Other category'))

    patch admin_course_unavailability_period_path(period), params: {
      course_unavailability_period: {
        starts_on: period.starts_on,
        ends_on: period.ends_on,
        course_ids: [other_course.id]
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(period.reload.courses).to contain_exactly(course)
  end

  it 'does not expose another platform period' do
    other_platform = create(:platform, name: 'Other platform')
    other_course = create(:course, category: create(:category, platform: other_platform, title: 'Other category'))
    period = create(:course_unavailability_period, platform: other_platform, courses: [other_course])

    get admin_course_unavailability_period_path(period)

    expect(response).to have_http_status(:not_found)
  end

  it 'warns before creating a period that conflicts with active discovery sessions' do
    discovery_session = create(:discovery_session, course:, starts_at: Time.zone.local(2026, 12, 22, 12))
    create_list(:discovery_registration, 2, discovery_session:, status: :confirmed)
    create(:discovery_registration, discovery_session:, status: :pending)

    expect do
      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2026-12-21',
          ends_on: '2027-01-04',
          course_ids: [course.id]
        }
      }
    end.not_to change(CourseUnavailabilityPeriod, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include(course.title, '22 décembre 2026', '2 inscriptions confirmées')
    expect(response.parsed_body.at_css('h1')['class'].split).to include('text-center', 'text-amber-500')
    expect(response.parsed_body.text).to include('Les inscriptions existantes seront conservées.')
    expect(response.parsed_body.css('input[name="course_unavailability_period[course_ids][]"]').pluck('value')).to eq([course.id.to_s])
    expect(response.parsed_body.at_css('input[name="course_unavailability_period[conflict_confirmation]"]')['value']).to eq('true')

    edit_link = response.parsed_body.xpath('//a').find { |link| link.text.include?('Modifier la période') }
    get edit_link['href']
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('value="2026-12-21"', 'value="2027-01-04"')

    expect do
      post admin_course_unavailability_periods_path, params: {
        course_unavailability_period: {
          starts_on: '2026-12-21',
          ends_on: '2027-01-04',
          course_ids: [course.id],
          conflict_confirmation: true
        }
      }
    end.to change(CourseUnavailabilityPeriod, :count).by(1)
  end

  it 'warns before updating a period and preserves it until confirmation' do
    period = create(:course_unavailability_period,
                    platform:,
                    courses: [course],
                    starts_on: Date.new(2026, 12, 1),
                    ends_on: Date.new(2026, 12, 2))
    create(:discovery_session, course:, starts_at: Time.zone.local(2026, 12, 22, 12))
    attributes = {
      starts_on: '2026-12-21',
      ends_on: '2027-01-04',
      course_ids: [course.id]
    }

    patch admin_course_unavailability_period_path(period), params: { course_unavailability_period: attributes }

    expect(response).to have_http_status(:unprocessable_content)
    expect(period.reload).to have_attributes(starts_on: Date.new(2026, 12, 1), ends_on: Date.new(2026, 12, 2))

    patch admin_course_unavailability_period_path(period), params: {
      course_unavailability_period: attributes.merge(conflict_confirmation: true)
    }

    expect(response).to redirect_to(admin_course_unavailability_period_path(period))
    expect(period.reload).to have_attributes(starts_on: Date.new(2026, 12, 21), ends_on: Date.new(2027, 1, 4))
  end
end
