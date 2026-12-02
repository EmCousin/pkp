# frozen_string_literal: true

module Admin
  class NavigationLinksController < BaseController
    before_action :set_navigation_link, only: %i[edit update destroy]

    def index
      @links_by_placement = navigation_links.includes(:labels).ordered.group_by(&:placement)
    end

    def new
      next_position = navigation_links.menu.maximum(:position).to_i + 1
      @navigation_link = navigation_links.build(position: [next_position, NavigationLink::MAX_POSITION].min)
      @navigation_link.labels.build(locale: I18n.default_locale.to_s)
    end

    def edit; end

    def create
      @navigation_link = navigation_links.build(navigation_link_params)
      return render_form(:new) if params[:add_label]

      if @navigation_link.save
        redirect_after_save
      else
        render_form(:new, status: :unprocessable_content)
      end
    end

    def update
      if params[:add_label]
        @navigation_link.assign_attributes(navigation_link_params)
        return render_form(:edit)
      end

      if @navigation_link.with_lock { @navigation_link.update(navigation_link_params) }
        redirect_after_save
      else
        render_form(:edit, status: :unprocessable_content)
      end
    end

    def destroy
      @navigation_link.destroy!
      redirect_to admin_navigation_links_path, notice: t('.success'), status: :see_other
    end

    private

    def render_form(template, status: :ok)
      @navigation_link.labels.build(locale: I18n.default_locale.to_s) unless @navigation_link.labels.any?(&:default_locale?)
      @navigation_link.labels.build if params[:add_label]

      render template, status:
    end

    def redirect_after_save
      redirect_to admin_navigation_links_path, notice: t("admin.navigation_links.#{action_name}.success"), status: :see_other
    end

    def navigation_links
      Current.platform.navigation_links
    end

    def set_navigation_link
      @navigation_link = navigation_links.find(params.expect(:id))
    end

    def navigation_link_params
      params.expect(navigation_link: [:placement, :audience, :position, :url, { labels_attributes: [%i[id locale text _destroy]] }])
    end
  end
end
