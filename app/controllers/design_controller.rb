# frozen_string_literal: true

# Reference page for the shared components. Routed in development and test only.
class DesignController < ApplicationController
  def show
    @subscription = Subscription.new
    @subscription.errors.add(:courses, :blank)
  end
end
