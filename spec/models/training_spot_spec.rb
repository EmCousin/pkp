# frozen_string_literal: true

require 'rails_helper'

describe TrainingSpot do
  subject(:spot) { build(:training_spot, latitude: 48.837704, longitude: 2.379561) }

  it { is_expected.to be_valid }

  it 'allows a spot without coordinates or map link' do
    expect(build(:training_spot, latitude: nil, longitude: nil, map_url: nil)).to be_valid
  end

  it 'requires a name unique on the platform regardless of case' do
    existing = create(:training_spot, name: 'Bercy')

    expect(build(:training_spot, platform: existing.platform, name: 'bercy ')).not_to be_valid
    expect(build(:training_spot, name: 'Bercy')).to be_valid
  end

  it 'requires latitude and longitude together' do
    expect(build(:training_spot, latitude: 48.8, longitude: nil)).not_to be_valid
    expect(build(:training_spot, latitude: nil, longitude: 2.3)).not_to be_valid
  end

  it 'checks coordinate ranges' do
    expect(build(:training_spot, latitude: 90.1, longitude: 2)).not_to be_valid
    expect(build(:training_spot, latitude: -90.1, longitude: 2)).not_to be_valid
    expect(build(:training_spot, latitude: 48, longitude: 180.1)).not_to be_valid
    expect(build(:training_spot, latitude: 90, longitude: -180)).to be_valid
  end

  it 'accepts only http and https map links' do
    ['https://maps.app.goo.gl/XGDxo3J16UDSFGbx9', 'http://example.com/map'].each do |url|
      expect(build(:training_spot, map_url: url)).to be_valid
    end
    ['javascript:alert(1)', 'ftp://example.com', 'https://', 'not a url', '//example.com'].each do |url|
      expect(build(:training_spot, map_url: url)).not_to be_valid, url
    end
  end

  it 'turns a blank map link into none' do
    expect(build(:training_spot, map_url: '  ').map_url).to be_nil
  end

  it 'cannot be deleted while a plan uses it' do
    plan = create(:training_spot_plan)

    expect(plan.training_spots.first.destroy).to be(false)
  end
end
