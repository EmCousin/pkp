# frozen_string_literal: true

module Dashboard
  class AgendasController < DashboardController
    def show
      members = current_user.members.active.where(platform: Current.platform)
      subscriptions = Subscription.confirmed.where(member: members)
                                  .includes(:member, :camp, courses: :course_unavailability_periods)
      @agenda = MemberAgenda.new(members:, subscriptions:)
    end
  end
end
