# frozen_string_literal: true

require 'rails_helper'

describe 'Admin navigation links', type: :request do # rubocop:disable Metrics/BlockLength
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let(:other_platform) { create(:platform) }
  let(:valid_params) do
    { navigation_link: { label_fr: 'Agenda', label_en: 'Schedule', url: 'https://example.org/agenda',
                         placement: 'menu', audience: 'signed_in', position: 2 } }
  end

  def link_for(**attributes)
    NavigationLink.create!({ platform:, label_fr: 'Lien', url: '/lien', position: 1 }.merge(attributes))
  end

  context 'when signed in as an admin' do # rubocop:disable Metrics/BlockLength
    before { sign_in create(:user, :admin, phone_number: '+33612345679') }

    it 'creates a link for the current platform' do
      expect { post admin_navigation_links_path, params: valid_params }
        .to change { platform.navigation_links.count }.by(1)

      expect(response).to redirect_to(admin_navigation_links_path)
      expect(platform.navigation_links.last).to have_attributes(
        label_fr: 'Agenda', label_en: 'Schedule', url: 'https://example.org/agenda',
        placement: 'menu', audience: 'signed_in', position: 2
      )
    end

    it 'lists, updates and deletes a link' do
      link = link_for(label_fr: 'Ancien')

      get admin_navigation_links_path
      expect(response.parsed_body.text).to include('Ancien')

      patch admin_navigation_link_path(link), params: { navigation_link: { label_fr: 'Nouveau', url: '/nouveau' } }
      expect(response).to redirect_to(admin_navigation_links_path)
      expect(link.reload).to have_attributes(label_fr: 'Nouveau', url: '/nouveau')

      expect { delete admin_navigation_link_path(link) }.to change(NavigationLink, :count).by(-1)
      expect(response).to redirect_to(admin_navigation_links_path)
    end

    it 'rejects unsafe or malformed destinations with an HTML error' do
      ['javascript:alert(1)', 'data:text/html,hi', '//evil.example', 'agenda', 'https://user:pw@example.org',
       'http://', '/with space', "/new\nline"].each do |url|
        expect do
          post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(url:) }
        end.not_to change(NavigationLink, :count), url

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body.at_css('[role="alert"]')).to be_present
      end
    end

    it 'rejects a blank French label, invalid enums and a non-positive position' do
      bad = [{ label_fr: '' }, { placement: 'sidebar' }, { audience: 'robots' }, { position: 0 }]

      bad.each do |override|
        expect do
          post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(override) }
        end.not_to change(NavigationLink, :count), override.inspect

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    it 'keeps the stored link when an update is invalid' do
      link = link_for

      patch admin_navigation_link_path(link), params: { navigation_link: { url: 'javascript:alert(1)' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(link.reload.url).to eq('/lien')
    end

    it 'cannot see or change another platform link' do
      foreign = NavigationLink.create!(platform: other_platform, label_fr: 'Étranger', url: '/x', position: 1)

      get admin_navigation_links_path
      expect(response.parsed_body.text).not_to include('Étranger')

      get edit_admin_navigation_link_path(foreign)
      expect(response).to have_http_status(:not_found)

      patch admin_navigation_link_path(foreign), params: { navigation_link: { label_fr: 'Piraté' } }
      expect(response).to have_http_status(:not_found)

      expect { delete admin_navigation_link_path(foreign) }.not_to change(NavigationLink, :count)
      expect(response).to have_http_status(:not_found)
      expect(foreign.reload.label_fr).to eq('Étranger')
    end
  end

  context 'without admin rights' do
    it 'does not let a coach or a member manage links' do
      link = link_for

      [create(:user, coach: true, phone_number: '+33612345680'), create(:user, phone_number: '+33612345681')].each do |user|
        sign_in user

        get edit_admin_navigation_link_path(link)
        expect(response).not_to have_http_status(:ok)

        expect { post admin_navigation_links_path, params: valid_params }.not_to change(NavigationLink, :count)
        patch admin_navigation_link_path(link), params: { navigation_link: { label_fr: 'Piraté' } }
        expect { delete admin_navigation_link_path(link) }.not_to change(NavigationLink, :count)
        expect(link.reload.label_fr).to eq('Lien')
        sign_out :user
      end
    end

    it 'redirects a visitor to sign in' do
      get admin_navigation_links_path

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'rendering on the site' do # rubocop:disable Metrics/BlockLength
    def hrefs(selector)
      response.parsed_body.css("#{selector} a").pluck('href')
    end

    before do
      link_for(label_fr: 'Menu deux', url: '/menu-2', position: 2)
      link_for(label_fr: 'Menu un', url: '/menu-1', position: 1)
      link_for(label_fr: 'Visiteur', url: '/visiteur', placement: 'menu', audience: 'signed_out')
      link_for(label_fr: 'Membre', url: '/membre', placement: 'menu', audience: 'signed_in', position: 3)
      link_for(label_fr: 'Pied', url: '/pied', placement: 'footer', position: 1)
      NavigationLink.create!(platform: other_platform, label_fr: 'Étranger', url: '/etranger', position: 1)
    end

    it 'shows everyone and signed-out links, in position order, to a visitor' do
      get new_user_session_path

      expect(hrefs('nav')).to include('/menu-1', '/menu-2', '/visiteur')
      expect(hrefs('nav')).not_to include('/membre', '/etranger')
      expect(hrefs('nav').index('/menu-1')).to be < hrefs('nav').index('/menu-2')
      expect(hrefs('footer')).to include('/pied')
    end

    it 'shows everyone and signed-in links to a signed-in user, and keeps the footer separate' do
      sign_in create(:user, phone_number: '+33612345682')

      get dashboard_members_path

      expect(hrefs('nav')).to include('/menu-1', '/menu-2', '/membre')
      expect(hrefs('nav')).not_to include('/visiteur', '/pied', '/etranger')
      expect(hrefs('footer')).to include('/pied')
    end

    it 'shows the English label with I18n.with_locale and falls back to French' do
      link_for(label_fr: 'Agenda', label_en: 'Schedule', url: '/agenda', position: 9)
      link_for(label_fr: 'Sans anglais', label_en: nil, url: '/sans-anglais', position: 10)

      I18n.with_locale(:en) { get new_user_session_path }
      texts = response.parsed_body.css('nav a').map { |link| link.text.strip }
      expect(texts).to include('Schedule', 'Sans anglais')
      expect(texts).not_to include('Agenda')

      get new_user_session_path
      expect(response.parsed_body.css('nav a').map { |link| link.text.strip }).to include('Agenda')
    end
  end
end
