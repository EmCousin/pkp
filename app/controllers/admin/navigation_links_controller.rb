# frozen_string_literal: true

module Admin
  class NavigationLinksController < BaseController
    before_action :set_navigation_link, only: %i[edit update destroy]

    def index
      @links_by_placement = navigation_links.ordered.group_by(&:placement)
    end

    def new
      next_position = navigation_links.menu.maximum(:position).to_i + 1
      @navigation_link = navigation_links.build(position: [next_position, NavigationLink::MAX_POSITION].min)
    end

    def edit; end

    def create
      @navigation_link = navigation_links.build(navigation_link_params)
      if @navigation_link.save
        redirect_to admin_navigation_links_path, notice: t('.success'), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if @navigation_link.update(navigation_link_params)
        redirect_to admin_navigation_links_path, notice: t('.success'), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @navigation_link.destroy!
      redirect_to admin_navigation_links_path, notice: t('.success'), status: :see_other
    end

    private

    def navigation_links
      Current.platform.navigation_links
    end

    def set_navigation_link
      @navigation_link = navigation_links.find(params.expect(:id))
    end

    def navigation_link_params
      params.expect(navigation_link: %i[placement audience position label_fr label_en url])
    end
  end
end
