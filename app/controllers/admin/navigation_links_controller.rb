# frozen_string_literal: true

module Admin
  class NavigationLinksController < BaseController
    before_action :set_navigation_link, only: %i[edit update destroy]

    def index
      @navigation_links = Current.platform.navigation_links.includes(:navigation_link_labels).ordered
    end

    def new
      next_position = Current.platform.navigation_links.where(type: SiteBuilder::MenuLink.sti_name).maximum(:position).to_i + 1
      @navigation_link = SiteBuilder::MenuLink.new(platform: Current.platform, position: next_position)
      @navigation_link.navigation_link_labels.build(locale: I18n.default_locale.to_s)
    end

    def edit; end

    def create
      @navigation_link = Current.platform.navigation_links.build(navigation_link_params)
      if params[:add_label]
        @navigation_link.navigation_link_labels.build
        return render :new
      end

      if @navigation_link.save
        redirect_to admin_navigation_links_path, notice: t('.success'), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if params[:add_label]
        @navigation_link.assign_attributes(navigation_link_params)
        @navigation_link.navigation_link_labels.build
        return render :edit
      end

      # Reload under the lock so locale validation sees labels saved by another editor.
      if @navigation_link.with_lock { @navigation_link.update(navigation_link_params) }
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

    def set_navigation_link
      @navigation_link = Current.platform.navigation_links.find(params.expect(:id))
    end

    def navigation_link_params
      attributes = params.expect(navigation_link: [:placement, :audience, :position, :url,
                                                   { navigation_link_labels_attributes: [%i[id locale text _destroy]] }])
      attributes[:type] = SiteBuilder::NavigationLink::PLACEMENTS[attributes.delete(:placement)] if attributes.key?(:placement)
      attributes
    end
  end
end
