# frozen_string_literal: true

require 'rails_helper'

describe 'Admin credit notes and manual invoices', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:subscription) { create(:subscription, courses: [create(:course)]) }

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  # Prawn writes text as hex strings.
  def pdf_includes?(pdf, text)
    pdf.downcase.include?(text.unpack1('H*'))
  end

  it 'attaches a credit note with the company details from config/company.yml' do
    post admin_subscription_credit_notes_path(subscription), params: { subscription: { credit_note_amount: '12,50' } }

    expect(response).to redirect_to(admin_subscription_path(subscription))
    pdf = subscription.reload.credit_notes.last.download
    expect(pdf_includes?(pdf, Rails.application.config.company[:siret].to_s)).to be(true)
    expect(pdf_includes?(pdf, 'XXXX')).to be(false)
  end

  it 'rejects an amount above the fee' do
    post admin_subscription_credit_notes_path(subscription), params: { subscription: { credit_note_amount: subscription.fee + 1 } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(subscription.reload.credit_notes).not_to be_attached
  end

  it 'attaches a manually uploaded invoice' do
    get edit_admin_subscription_invoice_path(subscription)
    expect(response).to have_http_status(:ok)

    patch admin_subscription_invoice_path(subscription), params: {
      subscription: { invoice: Rack::Test::UploadedFile.new(Rails.root.join('spec/support/file_examples/avatar.jpg'), 'image/jpeg') }
    }

    expect(response).to redirect_to(admin_subscription_path(subscription))
    expect(subscription.reload.invoice).to be_attached
  end

  it 'refuses a manual invoice next to a Pennylane invoice' do
    invoiced = create(:subscription, courses: [create(:course)], paid_at: Time.current)

    get edit_admin_subscription_invoice_path(invoiced)

    expect(invoiced.billing_invoice).to be_present
    expect(response).to redirect_to(admin_subscription_path(invoiced))
  end
end
