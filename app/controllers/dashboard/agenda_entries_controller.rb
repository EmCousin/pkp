# frozen_string_literal: true

module Dashboard
  class AgendaEntriesController < DashboardController
    def show
      date = Date.iso8601(params[:date])
      @agenda = MemberAgenda.for(user: current_user, platform: Current.platform, month: date)
      @entry = @agenda.find_entry(kind: params.expect(:kind), source_id: entry_source_id, starts_on: date)
      raise ActiveRecord::RecordNotFound unless @entry

      @month = MemberAgenda.parse_month(params[:month]) || date.beginning_of_month
    rescue Date::Error
      raise ActiveRecord::RecordNotFound
    end

    private

    def entry_source_id
      Integer(params.expect(:source_id), 10, exception: false)
    end
  end
end
