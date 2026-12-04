# frozen_string_literal: true

require 'rails_helper'

describe 'Admin delete confirmations', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:course) { create(:course) }
  let(:member) { create(:member) }
  let!(:subscription) { create(:subscription, member:, courses: [course]) }

  before { sign_in create(:user, :admin, phone_number: '+33612345679') }

  # Turbo reads the message from the form or from its submit button. Every delete form for the path must ask.
  def confirm_messages(path)
    delete_forms = response.parsed_body.css('form').select do |form|
      form['action'] == path && form.at_css('input[name=_method][value=delete]')
    end
    delete_forms.map do |form|
      form['data-turbo-confirm'] || form.at_css('[type=submit]')&.[]('data-turbo-confirm')
    end
  end

  it 'asks before deleting a subscription' do
    get admin_subscription_path(subscription)

    messages = confirm_messages(admin_subscription_path(subscription, format: :html))
    expect(messages.size).to eq(2)
    expect(messages).to all(be_present)
  end

  it 'asks before deleting a course, from its page and from the list' do
    get admin_course_path(course)
    expect(confirm_messages(admin_course_path(course))).to contain_exactly(be_present)

    get admin_courses_path
    expect(confirm_messages(admin_course_path(course))).to contain_exactly(be_present)
  end

  it 'asks before removing a member from a course' do
    get admin_course_path(course)

    messages = confirm_messages(unlink_course_admin_subscription_path(subscription.id, course_id: course.id))
    expect(messages).to contain_exactly(include(member.full_name))
  end

  it 'asks before deleting a member' do
    other = create(:member)

    get admin_member_path(other)

    expect(confirm_messages(admin_member_path(other))).to contain_exactly(be_present)
  end
end
