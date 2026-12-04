# frozen_string_literal: true

module Admin
  class InvoicesController < Admin::Abstract::SubscriptionsController
    before_action :set_subscription!, only: %i[show create edit update]
    before_action :reject_pennylane_invoice!, only: %i[edit update]

    def show; end

    def edit; end

    def create
      invoice = @subscription.billing_invoice
      queued = invoice ? invoice.retry! : @subscription.request_billing_invoice!

      if queued
        redirect_to admin_subscription_path(@subscription.id), notice: t('.queued'), status: :see_other
      else
        redirect_to admin_subscription_path(@subscription.id), alert: t('.not_queued'), status: :see_other
      end
    end

    def update
      if @subscription.update(subscription_params)
        redirect_to admin_subscription_path(@subscription.id), notice: t('.success'), status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    # Manual upload is for subscriptions invoiced outside Pennylane. Next to a Pennylane invoice it would create a second one.
    def reject_pennylane_invoice!
      return unless @subscription.billing_invoice

      redirect_to admin_subscription_path(@subscription), alert: t('admin.invoices.edit.pennylane_invoice'), status: :see_other
    end

    def subscription_params
      params.expect(subscription: [:invoice])
    end
  end
end
