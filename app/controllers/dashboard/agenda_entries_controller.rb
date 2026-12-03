# frozen_string_literal: true

module Dashboard
  class AgendaEntriesController < DashboardController
    def show
      date = Date.iso8601(params[:date])
      @agenda = MemberAgenda.for(user: current_user, platform: Current.platform, month: date)
      @entry = @agenda.find_entry(kind: params.expect(:kind), source_id: entry_source_id, starts_on: date)
      raise ActiveRecord::RecordNotFound unless @entry

      @month = requested_month || @agenda.month
      @training_spot = training_spot
    rescue Date::Error
      raise ActiveRecord::RecordNotFound
    end

    private

    def requested_month
      MemberAgenda.parse_month(params[:month])
    end

    def training_spot
      return unless @entry.course? && !@entry.cancelled

      TrainingSpotPlan.spot_for(course: @entry.source, date: @entry.starts_on)
    end

    def entry_source_id
      Integer(params.expect(:source_id), 10, exception: false)
    end
  end
end
