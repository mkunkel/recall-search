# frozen_string_literal: true

require 'rufus-scheduler'
require 'tzinfo'

module RecallSearch
  class Scheduler
    CENTRAL = TZInfo::Timezone.get('America/Chicago')

    def initialize(store:, fetcher: Fetcher, local_path: nil)
      @store = store
      @fetcher = fetcher
      @local_path = local_path
      @scheduler = Rufus::Scheduler.new
    end

    def start
      refresh_data
      schedule_daily_refresh
    end

    def refresh_data
      if @local_path && File.exist?(@local_path)
        @store.load_from_path(@local_path, source: @local_path)
        return
      end

      tempfile = @fetcher.download
      @store.load_from_path(tempfile.path, source: 'fda.gov')
    ensure
      tempfile&.close!
    end

    private

    def schedule_daily_refresh
      @scheduler.cron '0 9 * * *', timezone: 'America/Chicago' do
        refresh_data
      rescue StandardError => e
        warn "[recall-search] scheduled refresh failed: #{e.message}"
      end
    end
  end
end
