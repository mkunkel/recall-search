# frozen_string_literal: true

require 'rspec'
require 'rack/test'

require_relative 'spec_helper'

RSpec.configure do |config|
  config.include Rack::Test::Methods
end

def app
  RecallSearchApp
end

RSpec.describe RecallSearchApp do
  before do
    sample = File.expand_path('../recalls-market-withdrawals-safety-alerts.xlsx', __dir__)
    RecallSearchApp.settings.store.load_from_path(sample)
  end

  it 'returns the search page' do
    get '/'
    expect(last_response).to be_ok
    expect(last_response.body).to include('FDA Recall Search')
  end

  it 'returns autocomplete suggestions as json' do
    get '/autocomplete', q: 'weg'
    expect(last_response).to be_ok
    expect(JSON.parse(last_response.body)).to include('Wegmans')
  end

  it 'returns health information' do
    get '/health'
    expect(last_response).to be_ok
    body = JSON.parse(last_response.body)
    expect(body['status']).to eq('ok')
    expect(body['recalls']).to eq(711)
  end
end
