# frozen_string_literal: true

require 'sinatra/base'
require 'rack/utils'

require_relative 'lib/recall_search/fetcher'
require_relative 'lib/recall_search/store'
require_relative 'lib/recall_search/scheduler'

class RecallSearchApp < Sinatra::Base
  set :views, File.expand_path('views', __dir__)
  set :public_folder, File.expand_path('public', __dir__)

  configure do
    set :store, RecallSearch::Store.new
    set :scheduler, nil
  end

  helpers do
    def html_escape(text)
      Rack::Utils.escape_html(text.to_s)
    end
  end

  before do
    content_type :html, charset: 'utf-8'
  end

  get '/' do
    @query = params[:q].to_s
    @results = settings.store.search(@query)
    @loaded_at = settings.store.last_loaded_at
    @recall_count = settings.store.count
    erb :index
  end

  get '/autocomplete' do
    content_type :json
    suggestions = settings.store.autocomplete_suggestions(params[:q].to_s)
    suggestions.to_json
  end

  get '/health' do
    content_type :json
    {
      status: 'ok',
      recalls: settings.store.count,
      last_loaded_at: settings.store.last_loaded_at&.utc&.iso8601,
      source: settings.store.source
    }.to_json
  end

  def self.boot!
    local_sample = File.expand_path('recalls-market-withdrawals-safety-alerts.xlsx', __dir__)
    local_path = ENV['LOCAL_XLSX_PATH']
    local_path = local_sample if local_path.nil? && File.exist?(local_sample)

    scheduler = RecallSearch::Scheduler.new(
      store: settings.store,
      local_path: local_path
    )
    scheduler.start
    set :scheduler, scheduler
  end
end

RecallSearchApp.boot! unless ENV.fetch('RACK_ENV', 'development') == 'test'
