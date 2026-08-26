# frozen_string_literal: true

require 'roo'

module RecallSearch
  class Store
    HEADERS = {
      'Date' => :date,
      'Brand-Names' => :brand_names,
      'Product-Description' => :product_description,
      'Product-Types' => :product_types,
      'Recall-Reason-Description' => :recall_reason,
      'Company-Name' => :company_name,
      'Terminated Recall' => :terminated_recall
    }.freeze

    Result = Struct.new(
      :date,
      :brand_names,
      :product_description,
      :recall_reason,
      :company_name,
      keyword_init: true
    )

    def initialize
      @mutex = Mutex.new
      @recalls = []
      @last_loaded_at = nil
      @source = nil
    end

    attr_reader :last_loaded_at, :source

    def count
      @mutex.synchronize { @recalls.length }
    end

    def load_from_path(path, source: path)
      xlsx = Roo::Excelx.new(path)
      sheet = xlsx.sheet(0)
      headers = sheet.row(1).map(&:to_s)

      rows = sheet.each_row_streaming(offset: 1).map do |row|
        values = row.map { |cell| cell&.value.to_s.strip }
        Hash[headers.zip(values)]
      end

      active = rows.reject { |row| row['Terminated Recall'] == 'Terminated' }
      recalls = active.map { |row| build_recall(row) }

      @mutex.synchronize do
        @recalls = recalls
        @last_loaded_at = Time.now
        @source = source
      end

      recalls.length
    end

    def search(query)
      normalized = normalize(query)
      return all if normalized.empty?

      @mutex.synchronize do
        @recalls.select { |recall| matches?(recall, normalized) }
      end
    end

    def autocomplete_suggestions(query, limit: 10)
      normalized = normalize(query)
      return [] if normalized.empty?

      suggestions = @mutex.synchronize do
        brand_terms = @recalls.flat_map { |recall| split_list_field(recall.brand_names) }
        product_terms = @recalls.flat_map { |recall| split_list_field(recall.product_description) }
        company_terms = @recalls.map(&:company_name)
        (brand_terms + product_terms + company_terms).uniq
      end

      suggestions
        .select { |term| normalize(term).include?(normalized) }
        .sort_by { |term| [normalize(term).index(normalized) || 999, term.downcase] }
        .first(limit)
    end

    private

    def all
      @mutex.synchronize { @recalls.dup }
    end

    def build_recall(row)
      Result.new(
        date: row['Date'],
        brand_names: row['Brand-Names'],
        product_description: row['Product-Description'],
        recall_reason: row['Recall-Reason-Description'],
        company_name: row['Company-Name']
      )
    end

    def matches?(recall, normalized_query)
      searchable_fields(recall).any? { |field| fuzzy_match?(field, normalized_query) }
    end

    def searchable_fields(recall)
      [
        recall.brand_names,
        recall.company_name,
        recall.product_description,
        *split_list_field(recall.brand_names),
        *split_list_field(recall.product_description)
      ]
    end

    def fuzzy_match?(text, normalized_query)
      normalized_text = normalize(text)
      return true if normalized_text.include?(normalized_query)

      query_tokens = tokenize(normalized_query)
      text_tokens = tokenize(normalized_text)
      return false if query_tokens.empty?

      query_tokens.all? do |query_token|
        text_tokens.any? { |text_token| token_matches?(text_token, query_token) }
      end
    end

    def token_matches?(text_token, query_token)
      return true if text_token.include?(query_token) || query_token.include?(text_token)

      text_token.start_with?(query_token) || query_token.start_with?(text_token)
    end

    def split_list_field(text)
      text.to_s.split(', ').map { |part| part.strip.sub(/\Aand\s+/i, '') }.reject(&:empty?)
    end

    def normalize(text)
      text.to_s.downcase.strip
    end

    def tokenize(text)
      text.split(/\W+/).reject(&:empty?)
    end
  end
end
