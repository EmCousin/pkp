# frozen_string_literal: true

require 'rails_helper'

describe 'Admin navigation links', type: :request do # rubocop:disable Metrics/BlockLength
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let(:other_platform) { create(:platform) }
  let(:valid_params) do
    { navigation_link: { navigation_link_labels_attributes: [{ locale: 'fr', text: 'Agenda' }, { locale: 'en', text: 'Schedule' }],
                         url: 'https://example.org/agenda',
                         placement: 'menu', audience: 'signed_in', position: 2 } }
  end

  def link_for(text = 'Lien', **attributes)
    defaults = { platform:, navigation_link_labels_attributes: [{ locale: 'fr', text: }], url: '/lien', position: 1 }
    SiteBuilder::MenuLink.create!(defaults.merge(attributes))
  end

  context 'when signed in as an admin' do # rubocop:disable Metrics/BlockLength
    before { sign_in create(:user, :admin, phone_number: '+33612345679') }

    it 'creates a link for the current platform' do
      expect { post admin_navigation_links_path, params: valid_params }
        .to change { platform.navigation_links.count }.by(1)

      expect(response).to redirect_to(admin_navigation_links_path)
      link = platform.navigation_links.last
      expect(link).to be_a(SiteBuilder::MenuLink)
      expect(link).to have_attributes(url: 'https://example.org/agenda', audience: 'signed_in', position: 2)
      expect(link.navigation_link_labels.pluck(:locale, :text)).to contain_exactly(%w[fr Agenda], %w[en Schedule])
    end

    it 'lists, updates and deletes a link' do
      link = link_for('Ancien')

      get admin_navigation_links_path
      expect(response.parsed_body.text).to include('Ancien')

      patch admin_navigation_link_path(link), params: {
        navigation_link: { navigation_link_labels_attributes: [{ id: link.navigation_link_labels.first.id, text: 'Nouveau' }],
                           url: '/nouveau', placement: 'footer' }
      }
      expect(response).to redirect_to(admin_navigation_links_path)
      expect(SiteBuilder::FooterLink.find(link.id)).to have_attributes(label: 'Nouveau', url: '/nouveau')

      expect { delete admin_navigation_link_path(link) }.to change(SiteBuilder::NavigationLink, :count).by(-1)
      expect(response).to redirect_to(admin_navigation_links_path)
    end

    it 'rejects unsafe or malformed destinations with an HTML error' do
      ['javascript:alert(1)', 'data:text/html,hi', '//evil.example', 'agenda', 'https://user:pw@example.org',
       'http://', '/with space', "/new\nline"].each do |url|
        expect do
          post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(url:) }
        end.not_to change(SiteBuilder::NavigationLink, :count), url

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body.at_css('[role="alert"]')).to be_present
      end
    end

    it 'rejects a blank default label, invalid enums and a non-positive position' do
      bad = [{ navigation_link_labels_attributes: [{ locale: 'fr', text: '' }] }, { placement: 'sidebar' },
             { audience: 'robots' }, { position: 0 }, { position: 2**31 }]

      bad.each do |override|
        expect do
          post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(override) }
        end.not_to change(SiteBuilder::NavigationLink, :count), override.inspect

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    it 'rejects unsupported locale key formats and duplicate locales regardless of case' do
      [%w[en_US], %w[fr-CA FR-ca]].each do |locales|
        labels = valid_params[:navigation_link][:navigation_link_labels_attributes].first(1)
        labels += locales.map { |locale| { locale:, text: 'Translation' } }

        expect do
          post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(navigation_link_labels_attributes: labels) }
        end.not_to change(SiteBuilder::NavigationLink, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    it 'requires the configured default locale and prevents deleting its label' do
      allow(I18n).to receive(:default_locale).and_return(:en)
      labels = [{ locale: 'fr', text: 'Agenda' }]
      expect do
        post admin_navigation_links_path, params: { navigation_link: valid_params[:navigation_link].merge(navigation_link_labels_attributes: labels) }
      end.not_to change(SiteBuilder::NavigationLink, :count)
      expect(response).to have_http_status(:unprocessable_content)

      link = link_for(navigation_link_labels_attributes: [{ locale: 'en', text: 'Schedule' }])
      removal = [{ id: link.navigation_link_labels.first.id, _destroy: '1' }]
      expect do
        patch admin_navigation_link_path(link), params: { navigation_link: { navigation_link_labels_attributes: removal } }
      end.not_to(change { link.navigation_link_labels.reload.count })
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'keeps the stored link when an update is invalid' do
      link = link_for

      patch admin_navigation_link_path(link), params: { navigation_link: { url: 'javascript:alert(1)' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(link.reload.url).to eq('/lien')
    end

    it 'cannot see or change another platform link' do
      foreign = link_for('Étranger', platform: other_platform, url: '/x')

      get admin_navigation_links_path
      expect(response.parsed_body.text).not_to include('Étranger')

      get edit_admin_navigation_link_path(foreign)
      expect(response).to have_http_status(:not_found)

      patch admin_navigation_link_path(foreign), params: { navigation_link: { url: '/pirate' } }
      expect(response).to have_http_status(:not_found)

      expect { delete admin_navigation_link_path(foreign) }.not_to change(SiteBuilder::NavigationLink, :count)
      expect(response).to have_http_status(:not_found)
      expect(foreign.reload.url).to eq('/x')
    end
  end

  context 'without admin rights' do
    it 'does not let a coach or a member manage links' do
      link = link_for

      [create(:user, coach: true, phone_number: '+33612345680'), create(:user, phone_number: '+33612345681')].each do |user|
        sign_in user

        get edit_admin_navigation_link_path(link)
        expect(response).not_to have_http_status(:ok)

        expect { post admin_navigation_links_path, params: valid_params }.not_to change(SiteBuilder::NavigationLink, :count)
        patch admin_navigation_link_path(link), params: { navigation_link: { url: '/pirate' } }
        expect { delete admin_navigation_link_path(link) }.not_to change(SiteBuilder::NavigationLink, :count)
        expect(link.reload.url).to eq('/lien')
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
      link_for('Menu deux', url: '/menu-2', position: 2)
      link_for('Menu un', url: '/menu-1', position: 1)
      link_for('Visiteur', url: '/visiteur', audience: 'signed_out')
      link_for('Membre', url: '/membre', audience: 'signed_in', position: 3)
      SiteBuilder::FooterLink.create!(platform:, url: '/pied', position: 1,
                                      navigation_link_labels_attributes: [{ locale: 'fr', text: 'Pied' }])
      link_for('Étranger', platform: other_platform, url: '/etranger')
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
      link_for(url: '/agenda', position: 9, navigation_link_labels_attributes: valid_params[:navigation_link][:navigation_link_labels_attributes])
      link_for('Sans anglais', url: '/sans-anglais', position: 10)

      I18n.with_locale(:en) { get new_user_session_path }
      texts = response.parsed_body.css('nav a').map { |link| link.text.strip }
      expect(texts).to include('Schedule', 'Sans anglais')
      expect(texts).not_to include('Agenda')

      get new_user_session_path
      expect(response.parsed_body.css('nav a').map { |link| link.text.strip }).to include('Agenda')
    end

    it 'matches a regional locale and falls back directly to the configured default' do
      allow(I18n).to receive(:default_locale).and_return(:en)
      labels = [{ locale: 'en', text: 'Schedule' }, { locale: 'fr', text: 'Agenda' }, { locale: 'fr-CA', text: 'Horaire' }]
      link = link_for(navigation_link_labels_attributes: labels)

      expect(link.label(:'fr-CA')).to eq('Horaire')
      expect(link.label(:'fr-BE')).to eq('Schedule')
    end
  end
end
