# frozen_string_literal: true

require 'rack/test'
require_relative 'spec_helper'

RSpec.describe RecallSearch::Store do
  subject(:store) { described_class.new }

  let(:sample_path) do
    File.expand_path('../recalls-market-withdrawals-safety-alerts.xlsx', __dir__)
  end

  before { store.load_from_path(sample_path) }

  it 'drops terminated recalls' do
    expect(store.count).to eq(711)
  end

  it 'finds recalls by company name case-insensitively' do
    results = store.search('wegmans')
    expect(results).not_to be_empty
    expect(results.map(&:company_name)).to include('Wegmans')
  end

  it 'finds recalls by brand name' do
    results = store.search('publix deli')
    expect(results).not_to be_empty
    expect(results.first.brand_names).to include('Publix Deli')
  end

  it 'returns autocomplete suggestions' do
    suggestions = store.autocomplete_suggestions('weg')
    expect(suggestions).to include('Wegmans')
  end

  it 'includes individual product names from list-formatted descriptions' do
    suggestions = store.autocomplete_suggestions('neptun')
    expect(suggestions).to include("Neptune's Fix Elixir")
    expect(suggestions).to include("Neptune's Fix Extra Strength Elixir")
    expect(suggestions).to include("Neptune's Fix Tablets")
  end

  it 'finds recalls by individual product names in descriptions' do
    results = store.search("neptune's fix elixir")
    expect(results.map(&:company_name)).to include('Neptune Resources, LLC')
  end
end
