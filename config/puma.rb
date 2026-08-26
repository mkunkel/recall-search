# frozen_string_literal: true

port ENV.fetch('PORT', 4567)
environment ENV.fetch('RACK_ENV', 'production')
