# frozen_string_literal: true

require 'rails_helper'

describe 'Admin course selection', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let!(:courses) { create_list(:course, 2, category: create(:category, platform:)) }
  let(:attributes) { { starts_on: '2026-12-21', ends_on: '2027-01-04', course_ids: [courses.first.id] } }

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  it 'selects all platform courses or clears them without creating a period' do
    other_platform = create(:platform, name: 'Other platform')
    other_course = create(:course, category: create(:category, platform: other_platform, title: 'Other category'))

    %w[all none].each do |selection|
      expect do
        post admin_course_unavailability_periods_path,
             params: { course_selection: selection, course_unavailability_period: attributes }
      end.not_to change(CourseUnavailabilityPeriod, :count)

      expect(response).to have_http_status(:ok)
      selected = response.parsed_body.css('input[type="checkbox"][checked]').pluck('value')
      expect(selected).to match_array(selection == 'all' ? courses.map { |course| course.id.to_s } : [])
      expect(selected).not_to include(other_course.id.to_s)
      expect(response.parsed_body.at_css('input[type="date"]')['value']).to eq('2026-12-21')
    end
  end

  it 'previews selection changes without modifying a saved period' do
    period = create(:course_unavailability_period, platform:, courses: [courses.first])

    %w[all none].each do |selection|
      patch admin_course_unavailability_period_path(period),
            params: { course_selection: selection, course_unavailability_period: attributes }

      expect(response).to have_http_status(:ok)
      expect(period.reload.course_ids).to eq([courses.first.id])
      expect(period.starts_on).not_to eq(Date.new(2026, 12, 21))
      selected = response.parsed_body.css('input[type="checkbox"][checked]').pluck('value')
      expect(selected.size).to eq(selection == 'all' ? 2 : 0)
    end
  end

  it 'does not change saved courses when returning from confirmation to the edit form' do
    period = create(:course_unavailability_period, platform:, courses: [courses.first])

    get edit_admin_course_unavailability_period_path(period),
        params: { course_unavailability_period: attributes.merge(course_ids: [courses.last.id]) }

    expect(response).to have_http_status(:ok)
    expect(period.reload.course_ids).to eq([courses.first.id])
    expect(response.parsed_body.css('input[type="checkbox"][checked]').pluck('value')).to eq([courses.last.id.to_s])
  end

  it 'validates an empty selection when the admin saves after clearing all courses' do
    period = create(:course_unavailability_period, platform:, courses: [courses.first])

    patch admin_course_unavailability_period_path(period),
          params: { course_unavailability_period: attributes.merge(course_ids: ['']) }

    expect(response).to have_http_status(:unprocessable_content)
    expect(period.reload.course_ids).to eq([courses.first.id])
  end
end
