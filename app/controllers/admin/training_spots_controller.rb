# frozen_string_literal: true

module Admin
  class TrainingSpotsController < BaseController
    before_action :set_training_spot, only: %i[show edit update destroy]

    def index
      @training_spots = Current.platform.training_spots.order(:name)
    end

    def show; end

    def new
      @training_spot = Current.platform.training_spots.new
    end

    def edit; end

    def create
      @training_spot = Current.platform.training_spots.new(training_spot_params)
      if @training_spot.save
        redirect_to admin_training_spots_path, notice: t('.success'), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if @training_spot.update(training_spot_params)
        redirect_to admin_training_spots_path, notice: t('.success'), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      if @training_spot.destroy
        redirect_to admin_training_spots_path, notice: t('.success'), status: :see_other
      else
        redirect_to admin_training_spots_path, alert: t('.in_use'), status: :see_other
      end
    end

    private

    def set_training_spot
      @training_spot = Current.platform.training_spots.find(params.expect(:id))
    end

    def training_spot_params
      params.expect(training_spot: %i[name latitude longitude map_url])
    end
  end
end
