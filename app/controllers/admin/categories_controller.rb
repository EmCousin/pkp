# frozen_string_literal: true

module Admin
  class CategoriesController < BaseController
    before_action :set_category, only: %i[show edit update destroy]

    def index
      @categories = Current.platform.categories.order(:title)
    end

    def show; end

    def new
      @category = Current.platform.categories.new
      @category.pricings.build
    end

    def edit; end

    def create
      @category = Current.platform.categories.new(category_params)
      return add_pricing(:new) if params[:add_pricing]

      if @category.save
        redirect_to [:admin, @category], notice: t('.success'), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if params[:add_pricing]
        @category.assign_attributes(category_params)
        return add_pricing(:edit)
      end

      if @category.update(category_params)
        redirect_to admin_category_path(@category, success: true), notice: t('.success'), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      if @category.destroy
        redirect_back_or_to %i[admin categories], notice: t('.success'), status: :see_other
      else
        redirect_back_or_to %i[admin categories], alert: @category.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def renew_pricings
      renewed_count = PricingRenewal.new(year: @pricing_year).call
      message_key = renewed_count.zero? ? '.empty' : '.success'
      flash_type = renewed_count.zero? ? :alert : :notice

      redirect_to admin_categories_path,
                  flash: { flash_type => t(message_key, count: renewed_count) },
                  status: :see_other
    end

    private

    # "Ajouter une tarification" submits the form: keep what was typed, add an empty pricing row, save nothing.
    def add_pricing(template)
      @category.pricings.build
      render template
    end

    def category_params
      params.expect(category: [
                      :title,
                      :min_age,
                      :max_age,
                      { pricings_attributes: [%i[id name prices_string starts_at ends_at _destroy]] }
                    ])
    end

    def set_category
      @category = Current.platform.categories.find(params.expect(:id))
    end
  end
end
