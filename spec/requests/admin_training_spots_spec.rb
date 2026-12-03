# frozen_string_literal: true

require 'rails_helper'

describe 'Admin training spots', type: :request do
  include Devise::Test::IntegrationHelpers

  let(:platform) { Platform.find_by!(domain: 'example.com') }
  let(:valid_params) do
    { training_spot: { name: 'Bercy', latitude: '48.837704', longitude: '2.379561', map_url: 'https://maps.example/bercy' } }
  end

  describe 'access' do
    it 'redirects a visitor to sign in' do
      get admin_training_spots_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it 'keeps members out of every action' do
      spot = create(:training_spot, platform:)
      sign_in create(:user, phone_number: '+33612345679')

      get admin_training_spots_path
      expect(response).not_to have_http_status(:ok)
      expect { post admin_training_spots_path, params: valid_params }.not_to change(TrainingSpot, :count)
      sign_in create(:user, phone_number: '+33612345680')
      patch admin_training_spot_path(spot), params: { training_spot: { name: 'Pirate' } }
      expect { delete admin_training_spot_path(spot) }.not_to change(TrainingSpot, :count)
      expect(spot.reload.name).not_to eq('Pirate')
    end
  end

  context 'as an admin' do
    before { sign_in create(:user, :admin, phone_number: '+33612345679') }

    it 'creates, lists, updates and deletes a spot without JavaScript' do
      get new_admin_training_spot_path
      expect(response.parsed_body.css('input[name^="training_spot["]').pluck('name'))
        .to include('training_spot[name]', 'training_spot[latitude]', 'training_spot[longitude]', 'training_spot[map_url]')

      expect { post admin_training_spots_path, params: valid_params }.to change(platform.training_spots, :count).by(1)
      expect(response).to redirect_to(admin_training_spots_path)
      spot = TrainingSpot.last
      expect(spot).to have_attributes(name: 'Bercy', latitude: BigDecimal('48.837704'), longitude: BigDecimal('2.379561'))

      get admin_training_spots_path
      expect(response.parsed_body.text).to include('Bercy', 'Latitude 48.837704, longitude 2.379561')
      expect(response.parsed_body.at_css('a[href="https://maps.example/bercy"]')['rel']).to include('noopener')
      expect(response.parsed_body.at_css("h2 a[href='#{admin_training_spot_path(spot)}']").text).to eq('Bercy')

      get admin_training_spot_path(spot)
      expect(response.parsed_body.at_css('h1').text).to eq('Bercy')
      expect(response.parsed_body.text).to include('Latitude 48.837704, longitude 2.379561')
      expect(response.parsed_body.at_css('a[href="https://maps.example/bercy"]')).to be_present

      patch admin_training_spot_path(spot), params: { training_spot: { name: 'Bercy Village', latitude: '', longitude: '', map_url: '' } }
      expect(response).to redirect_to(admin_training_spots_path)
      expect(spot.reload).to have_attributes(name: 'Bercy Village', latitude: nil, longitude: nil, map_url: nil)

      expect { delete admin_training_spot_path(spot) }.to change(TrainingSpot, :count).by(-1)
    end

    it 'renders actionable validation errors' do
      post admin_training_spots_path, params: { training_spot: { name: '', latitude: '91', longitude: '', map_url: 'javascript:alert(1)' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css('[role=alert]').text).to include('Nom', 'Latitude', 'Longitude', 'Lien vers la carte')
    end

    it 'omits a stored map URL that bypassed validation' do
      spot = create(:training_spot, platform:)
      spot.update_column(:map_url, 'javascript:alert(1)')

      [admin_training_spots_path, admin_training_spot_path(spot)].each do |path|
        get path

        expect(response.parsed_body.css('main a[href^="javascript:"]')).to be_empty
        expect(response.parsed_body.text).not_to include('Voir sur la carte')
      end
    end

    it 'refuses to delete a spot used by a plan' do
      plan = create(:training_spot_plan, platform:)

      expect { delete admin_training_spot_path(plan.training_spots.first) }.not_to change(TrainingSpot, :count)

      expect(response).to redirect_to(admin_training_spots_path)
      expect(flash[:alert]).to include('utilisé par un plan')
    end

    it 'does not expose or change another platform spot' do
      other = create(:training_spot, name: 'Elsewhere')

      get admin_training_spots_path
      expect(response.body).not_to include('Elsewhere')
      get admin_training_spot_path(other)
      expect(response).to have_http_status(:not_found)
      get edit_admin_training_spot_path(other)
      expect(response).to have_http_status(:not_found)
      patch admin_training_spot_path(other), params: { training_spot: { name: 'Hijacked' } }
      expect(response).to have_http_status(:not_found)
      expect(other.reload.name).to eq('Elsewhere')
    end

    it 'renders in English' do
      I18n.with_locale(:en) do
        get admin_training_spots_path
        expect(response.parsed_body.text).to include('Training spots', 'No spots.')
      end
    end
  end
end
