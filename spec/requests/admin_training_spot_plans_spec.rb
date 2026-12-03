# frozen_string_literal: true

require 'rails_helper'

describe 'Admin training spot plans', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let(:category) { create(:category, platform:, title: 'Adulte') }
  let!(:monday_course) { create(:course, category:, title: 'Adultes lundi', weekday: :lundi) }
  let!(:wednesday_course) { create(:course, category:, title: 'Adultes mercredi', weekday: :mercredi) }
  let!(:bercy) { create(:training_spot, platform:, name: 'Bercy') }
  let!(:austerlitz) { create(:training_spot, platform:, name: 'Austerlitz') }
  let!(:olympiades) { create(:training_spot, platform:, name: 'Olympiades') }
  let(:valid_params) do
    {
      training_spot_plan: {
        name: 'Adultes mixte', starts_on: '2026-11-02', ends_on: '2026-12-20',
        course_ids: [monday_course.id, wednesday_course.id],
        ordered_spot_ids: [bercy.id, austerlitz.id, olympiades.id, '']
      }
    }
  end

  describe 'access' do
    it 'redirects a visitor to sign in' do
      get admin_training_spot_plans_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it 'keeps members out of every action' do
      plan = create(:training_spot_plan, platform:)
      sign_in create(:user, phone_number: '+33612345679')

      get admin_training_spot_plans_path
      expect(response).not_to have_http_status(:ok)
      expect { post admin_training_spot_plans_path, params: valid_params }.not_to change(TrainingSpotPlan, :count)
      patch admin_training_spot_plan_path(plan), params: { training_spot_plan: { name: 'Pirate' } }
      expect { delete admin_training_spot_plan_path(plan) }.not_to change(TrainingSpotPlan, :count)
      expect(plan.reload.name).not_to eq('Pirate')
    end
  end

  context 'as an admin' do
    before { sign_in create(:user, :admin, phone_number: '+33612345679') }

    it 'creates a rotation, lists it and resolves spots through the lookup' do
      get new_admin_training_spot_plan_path
      expect(response.parsed_body.css('select[name="training_spot_plan[ordered_spot_ids][]"]').size).to eq(1)
      expect(response.parsed_body.css('input[type=checkbox]').size).to eq(2)

      expect { post admin_training_spot_plans_path, params: valid_params }.to change(platform.training_spot_plans, :count).by(1)
      expect(response).to redirect_to(admin_training_spot_plans_path)

      lookup = ->(course, date) { TrainingSpotPlan.spot_for(course:, date: Date.parse(date))&.name }
      expect(lookup.call(monday_course, '2026-11-02')).to eq('Bercy')
      expect(lookup.call(wednesday_course, '2026-11-11')).to eq('Austerlitz')
      expect(lookup.call(monday_course, '2026-11-16')).to eq('Olympiades')
      expect(lookup.call(monday_course, '2026-12-14')).to eq('Bercy')
      expect(lookup.call(monday_course, '2026-12-21')).to be_nil

      get admin_training_spot_plans_path
      expect(response.parsed_body.text).to include('Adultes mixte', 'Du 02 novembre 2026 au 20 décembre 2026',
                                                   'Adultes lundi', 'Adultes mercredi')
      expect(response.parsed_body.css('article ul > li > a').map { |link| link['href'] })
        .to eq([admin_course_path(monday_course), admin_course_path(wednesday_course)])
      spots = response.parsed_body.css('article ol > li > a')
      expect(spots.map(&:text)).to eq(%w[Bercy Austerlitz Olympiades])
      expect(spots.map { |link| link['href'] }).to eq([bercy, austerlitz, olympiades].map { |spot| admin_training_spot_path(spot) })
    end

    it 'edits dates, courses and spot order' do
      plan = create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id, austerlitz.id])

      get edit_admin_training_spot_plan_path(plan)
      selected = response.parsed_body.css('select option[selected]').map(&:text)
      expect(selected).to eq(%w[Bercy Austerlitz])

      patch admin_training_spot_plan_path(plan), params: { training_spot_plan: {
        name: 'Renamed', starts_on: '2026-11-02', ends_on: '2026-12-13',
        course_ids: [wednesday_course.id], ordered_spot_ids: [olympiades.id, '', bercy.id]
      } }

      expect(response).to redirect_to(admin_training_spot_plans_path)
      plan.reload
      expect(plan).to have_attributes(name: 'Renamed', ends_on: Date.new(2026, 12, 13))
      expect(plan.courses).to contain_exactly(wednesday_course)
      expect(plan.stops.map { |stop| stop.training_spot.name }).to eq(%w[Olympiades Bercy])
    end

    it 'adds a spot field without saving and keeps the entered values' do
      fields = valid_params[:training_spot_plan].merge(ordered_spot_ids: [bercy.id])
      expect do
        post admin_training_spot_plans_path, params: { training_spot_plan: fields, add_slot: '1' }
      end.not_to change(TrainingSpotPlan, :count)

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.css('select[name="training_spot_plan[ordered_spot_ids][]"]').size).to eq(2)
      expect(response.parsed_body.at_css('input[name="training_spot_plan[name]"]')['value']).to eq('Adultes mixte')
      expect(response.parsed_body.css('input[type=checkbox][checked]').size).to eq(2)
    end

    it 'removes a selected row from the draft without changing the saved plan' do
      plan = create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id, austerlitz.id])

      patch admin_training_spot_plan_path(plan), params: valid_params.merge(remove_slot: '1')

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.css('select option[selected]').map(&:text)).to eq(%w[Bercy Olympiades])
      expect(plan.reload.ordered_spot_ids).to eq([bercy.id, austerlitz.id])
    end

    it 'does not persist anything when adding a field while editing' do
      plan = create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id])

      patch admin_training_spot_plan_path(plan), params: valid_params.merge(add_slot: '1')

      expect(response).to have_http_status(:ok)
      expect(plan.reload.name).not_to eq('Adultes mixte')
      expect(plan.courses).to contain_exactly(monday_course)
      expect(plan.training_spots).to contain_exactly(bercy)
    end

    it 'renders validation errors and keeps the plan unchanged' do
      plan = create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id])

      patch admin_training_spot_plan_path(plan), params: { training_spot_plan: {
        name: '', starts_on: '2026-11-03', ends_on: '2026-11-01',
        course_ids: [wednesday_course.id], ordered_spot_ids: [bercy.id, austerlitz.id]
      } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css('[role=alert]').text).to include('Nom', 'Date de fin')
      plan.reload
      expect(plan.courses).to contain_exactly(monday_course)
      expect(plan.training_spots).to contain_exactly(bercy)
    end

    it 'requires a course and a spot' do
      post admin_training_spot_plans_path, params: { training_spot_plan: {
        name: 'Empty', starts_on: '2026-11-02', ends_on: '2026-11-08', course_ids: [''], ordered_spot_ids: ['', '', '']
      } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(TrainingSpotPlan.count).to eq(0)
    end

    it 'rejects an overlapping plan for the same course and names the conflict' do
      create(:training_spot_plan, platform:, name: 'Existing', courses: [monday_course],
                                  starts_on: Date.new(2026, 11, 2), ends_on: Date.new(2026, 12, 20))

      expect { post admin_training_spot_plans_path, params: valid_params }.not_to change(TrainingSpotPlan, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css('[role=alert]').text).to include('Existing')
    end

    it 'allows consecutive fixed cycles and other courses on the same dates' do
      create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id],
                                  starts_on: Date.new(2026, 11, 2), ends_on: Date.new(2026, 11, 22))

      post admin_training_spot_plans_path, params: { training_spot_plan: {
        name: 'Cycle 2', starts_on: '2026-11-23', ends_on: '2026-12-13',
        course_ids: [monday_course.id], ordered_spot_ids: [austerlitz.id]
      } }
      expect(response).to redirect_to(admin_training_spot_plans_path)

      post admin_training_spot_plans_path, params: { training_spot_plan: {
        name: 'Other course', starts_on: '2026-11-02', ends_on: '2026-11-22',
        course_ids: [wednesday_course.id], ordered_spot_ids: [austerlitz.id]
      } }
      expect(response).to redirect_to(admin_training_spot_plans_path)
    end

    it 'ignores forged courses and rejects forged spots from another platform' do
      other_platform = create(:platform)
      foreign_course = create(:course, category: create(:category, platform: other_platform, title: 'Foreign'))
      foreign_spot = create(:training_spot, platform: other_platform)

      post admin_training_spot_plans_path, params: { training_spot_plan: {
        name: 'Forged', starts_on: '2026-11-02', ends_on: '2026-11-08',
        course_ids: [foreign_course.id], ordered_spot_ids: [bercy.id]
      } }
      expect(response).to have_http_status(:unprocessable_content)

      post admin_training_spot_plans_path, params: { training_spot_plan: {
        name: 'Forged', starts_on: '2026-11-02', ends_on: '2026-11-08',
        course_ids: [monday_course.id], ordered_spot_ids: [foreign_spot.id]
      } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(TrainingSpotPlan.count).to eq(0)
    end

    it 'deletes a plan but keeps its courses and spots' do
      plan = create(:training_spot_plan, platform:, courses: [monday_course], ordered_spot_ids: [bercy.id])

      expect { delete admin_training_spot_plan_path(plan) }.to change(TrainingSpotPlan, :count).by(-1)

      expect(response).to redirect_to(admin_training_spot_plans_path)
      expect(monday_course.reload).to be_persisted
      expect(bercy.reload).to be_persisted
    end

    it 'does not expose another platform plan' do
      plan = create(:training_spot_plan)

      get edit_admin_training_spot_plan_path(plan)

      expect(response).to have_http_status(:not_found)
    end

    it 'renders in English' do
      I18n.with_locale(:en) do
        get new_admin_training_spot_plan_path

        expect(response.parsed_body.text).to include('New plan', 'Week 1', 'Add a spot', 'Courses')
      end
    end
  end
end
