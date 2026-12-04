# frozen_string_literal: true

module Admin
  class CreditNotesController < Admin::Abstract::SubscriptionsController
    before_action :set_subscription!, only: %i[new create]
    before_action :reject_pennylane_invoice!, only: %i[new create]

    def new; end

    def create
      amount = credit_note_amount
      return render_invalid_amount unless amount&.positive? && amount <= @subscription.fee

      attach_credit_note(CreditNotePdf.new(subscription: @subscription, amount:))
      redirect_to admin_subscription_path(@subscription.id), notice: t('.success'), status: :see_other
    end

    private

    def reject_pennylane_invoice!
      return unless @subscription.billing_invoice

      redirect_to admin_subscription_path(@subscription), alert: t('.pennylane_invoice'), status: :see_other
    end

    def render_invalid_amount
      @subscription.credit_note_amount = params.dig(:subscription, :credit_note_amount)
      @subscription.errors.add(:credit_note_amount, t('.invalid_amount', max: helpers.number_to_euros(@subscription.fee)))
      render :new, status: :unprocessable_content
    end

    def attach_credit_note(credit_note)
      @subscription.credit_notes.attach(io: StringIO.new(credit_note.render), filename: credit_note.filename,
                                        content_type: 'application/pdf')
    end

    # Accepts "12,50" as well as "12.50".
    def credit_note_amount
      BigDecimal(params.expect(subscription: [:credit_note_amount])[:credit_note_amount].to_s.tr(',', '.'), exception: false)
    end
  end
end
