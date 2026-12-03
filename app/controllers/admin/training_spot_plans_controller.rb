# frozen_string_literal: true

module Admin
  class TrainingSpotPlansController < BaseController
    MIN_SLOTS = 1
    MAX_SLOTS = 20

    before_action :set_training_spot_plan, only: %i[edit update destroy]
    before_action :set_form_choices, only: %i[new create edit update]

    def index
      plans = Current.platform.training_spot_plans.includes(:courses, stops: :training_spot)
      @training_spot_plans = plans.order(starts_on: :desc, id: :desc)
    end

    def new
      @training_spot_plan = Current.platform.training_spot_plans.new
      @slots = MIN_SLOTS
    end

    def edit
      @slots = slots_for(@training_spot_plan)
    end

    def create
      @training_spot_plan = Current.platform.training_spot_plans.new
      return preview(:new) if params[:add_slot] || params[:remove_slot]

      respond_to_save(:new)
    end

    def update
      return preview(:edit) if params[:add_slot] || params[:remove_slot]

      respond_to_save(:edit)
    end

    def destroy
      @training_spot_plan.destroy!
      redirect_to admin_training_spot_plans_path, notice: t('.success'), status: :see_other
    end

    private

    def set_training_spot_plan
      @training_spot_plan = Current.platform.training_spot_plans.find(params.expect(:id))
    end

    def set_form_choices
      @courses = Current.platform.courses.includes(:category).order('categories.title', :weekday, :title)
      @training_spots = Current.platform.training_spots.order(:name)
    end

    def training_spot_plan_params
      params.expect(training_spot_plan: [:name, :starts_on, :ends_on, { course_ids: [], ordered_spot_ids: [] }])
    end

    def selected_courses
      @courses.where(id: training_spot_plan_params[:course_ids]).to_a
    end

    def preview(form_action)
      @training_spot_plan.assign_attributes(training_spot_plan_params.except(:course_ids, :ordered_spot_ids))
      # Association writers persist immediately on saved records. A preview must not.
      @training_spot_plan.association(:courses).target = selected_courses
      @preview_spot_ids = preview_spot_ids
      @slots = @preview_spot_ids.size.clamp(MIN_SLOTS, MAX_SLOTS)
      render form_action
    end

    def preview_spot_ids
      ids = Array(training_spot_plan_params[:ordered_spot_ids]).first(MAX_SLOTS)
      index = Integer(params[:remove_slot].to_s, 10, exception: false)
      if index&.between?(0, ids.size - 1)
        ids.delete_at(index)
      elsif params[:add_slot] && ids.size < MAX_SLOTS
        ids << nil
      end
      ids
    end

    def respond_to_save(form_action)
      if save_plan
        redirect_to admin_training_spot_plans_path, notice: t('.success'), status: :see_other
      else
        @slots = [slots_for(@training_spot_plan), params[:slots].to_i].max.clamp(MIN_SLOTS, MAX_SLOTS)
        render form_action, status: :unprocessable_content
      end
    end

    # Plans for different groups share courses and dates, so saves are serialized on the platform
    # row (as other admin forms lock their parent) to make the overlap check race free.
    def save_plan
      Current.platform.with_lock do
        @training_spot_plan.assign_attributes(training_spot_plan_params.except(:course_ids))
        @training_spot_plan.courses = selected_courses
        @training_spot_plan.save.tap { |saved| raise ActiveRecord::Rollback unless saved }
      end
    end

    def slots_for(plan)
      plan.ordered_spot_ids.size.clamp(MIN_SLOTS, MAX_SLOTS)
    end
  end
end
