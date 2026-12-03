# frozen_string_literal: true

require 'rails_helper'

# rubocop:disable Metrics/BlockLength
describe 'Dashboard medical certificates', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }
  let(:member) { create(:member, user:) }
  let(:course) { create(:course, category: create(:category)) }
  let(:file) do
    Rack::Test::UploadedFile.new(Rails.root.join('spec/support/file_examples/avatar.jpg'))
  end
  let(:subscription) do
    create(
      :subscription,
      member:,
      courses: [course],
      terms_accepted_at: Time.current,
      doctor_certified_at: Time.current,
      medical_certificate: file,
      medical_certificate_validated_at: Time.current
    )
  end

  before { sign_in user }

  describe 'GET edit' do
    it 'shows the third step with the certificate actions outside the main form' do
      get edit_dashboard_subscription_medical_certificate_path(subscription)

      page = Nokogiri::HTML(response.body)
      expect(response).to have_http_status(:ok)
      expect(page.text).to include('Étape 3 sur 4 · Certificat médical')
      expect(page.at_css('label.choice input#subscription_doctor_certified[required]')).to be_present
      expect(page.at_css('form form')).to be_nil
      expect(page.at_css('form[action$="/medical_certificate"] input[type=submit]')['value']).to eq('Continuer')
      expect(page.at_css('form[action$="/medical_certificate"] input[name=_method][value=delete]')).to be_present
    end
  end

  describe 'PATCH update' do
    it 'requires a new admin validation after the certificate is replaced' do
      subscription.update!(paid_at: Time.current, payment_method: :cash)

      patch dashboard_subscription_medical_certificate_path(subscription), params: {
        subscription: { doctor_certified: '1', medical_certificate: file }
      }

      expect(subscription.reload.medical_certificate_validated_at).to be_nil
      expect(subscription).not_to be_confirmed
    end
  end

  describe 'DELETE destroy' do
    it "lets the member remove their own attachment when it isn't the actual certificate" do
      delete dashboard_subscription_medical_certificate_path(subscription)

      expect(response).to redirect_to(edit_dashboard_subscription_medical_certificate_path(subscription))
      expect(subscription.reload.medical_certificate).not_to be_attached
      expect(subscription.medical_certificate_validated_at).to be_nil
      expect(subscription.doctor_certified_at).to be_present
    end

    it 'refuses to purge a certificate that a later season subscription relies on' do
      subscription # force creation of the source certificate before the dependent subscription is built
      later_subscription = create(
        :subscription,
        member:,
        courses: [course],
        year: Subscription.current_year + 1,
        terms_accepted_at: Time.current
      )
      later_subscription.update!(paid_at: Time.current, payment_method: :cash)
      expect(later_subscription).to be_completed

      delete dashboard_subscription_medical_certificate_path(subscription)

      expect(response).to redirect_to(edit_dashboard_subscription_medical_certificate_path(subscription))
      expect(subscription.reload.medical_certificate).to be_attached
      expect(later_subscription.reload).to be_completed
    end

    it 'refuses to remove the certificate from an already confirmed subscription' do
      subscription.update!(paid_at: Time.current, payment_method: :cash)
      subscription.confirm!

      delete dashboard_subscription_medical_certificate_path(subscription)

      expect(response).to redirect_to(edit_dashboard_subscription_medical_certificate_path(subscription))
      expect(subscription.reload.medical_certificate).to be_attached
      expect(subscription.medical_certificate_validated_at).to be_present
    end
  end
end
# rubocop:enable Metrics/BlockLength
