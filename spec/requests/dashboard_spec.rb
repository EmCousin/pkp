# frozen_string_literal: true

require 'rails_helper'

describe 'Member dashboard', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:agenda_url) { 'https://www.parkourparis.fr/agenda' }

  it 'links to the public agenda in the desktop and mobile member menus and the footer' do
    sign_in create(:user, phone_number: '+33612345678')

    get root_path

    expect(response).to have_http_status(:ok)
    assert_select 'nav a[href=?]', agenda_url, text: 'Agenda', count: 2
    assert_select 'footer a[href=?]', agenda_url, text: 'Agenda', count: 1
  end

  it 'links to the public agenda in the footer before sign-in' do
    get new_user_session_path

    expect(response).to have_http_status(:ok)
    assert_select 'footer a[href=?]', agenda_url, text: 'Agenda', count: 1
  end
end
