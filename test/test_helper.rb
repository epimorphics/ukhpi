require 'simplecov'
SimpleCov.start do
  add_filter '/test/'
  add_filter '/config/'
end

ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../config/environment', __dir__)
require 'rails/test_help'

# Sentry is set up only where a DSN is set, which is never in tests. Set it up
# with the app's own settings and no DSN, so nothing is sent; the tests of what
# is reported then call Sentry::TestHelper#setup_sentry_test, which captures
# events in memory.
Sentry.init { |config| SentrySettings.configure(config) }

require 'capybara/rails'
require 'json_expressions/minitest'
require 'minitest/rails'
require 'minitest/reporters'
require 'mocha/minitest'
require 'vcr'

VCR.configure do |config|
  config.cassette_library_dir = 'test/fixtures/vcr_cassettes'
  config.hook_into :faraday
end

# Minitest assertions

module MiniTest
  # :nodoc:
  module Assertions
    def assert_well_formed_html(fragment)
      doc = Nokogiri::XML(fragment)
      assert_empty doc.errors
    end

    def assert_truthy(proposition)
      assert proposition
    end

    def assert_not_truthy(proposition)
      assert_not proposition
    end
  end
end

Object.infect_an_assertion :assert_truthy, :must_be_truthy, :unary
Object.infect_an_assertion :assert_not_truthy, :must_not_be_truthy, :unary
