# frozen_string_literal: true

require 'rails_helper'

describe 'Design components page', type: :request do
  it 'renders every shared component without signing in' do
    get design_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Étape 1 sur 4 · Cours')
    expect(response.body).to include('class="badge badge-success"')
    expect(response.body).to include('class="alert alert-danger" role="alert"')
    expect(response.body).to include('class="field-error"')
  end
end
