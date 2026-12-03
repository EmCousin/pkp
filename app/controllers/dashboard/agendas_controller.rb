# frozen_string_literal: true

module Dashboard
  class AgendasController < DashboardController
    def show
      @agenda = MemberAgenda.for(user: current_user, platform: Current.platform,
                                 month: MemberAgenda.parse_month(params[:month]))
    end
  end
end
