require 'test_helper'

# Unit tests on the Sentry settings in config/initializers/sentry.rb
class SentrySettingsTest < ActiveSupport::TestCase
  describe 'SentrySettings.validate!' do
    STANDARD = {
      'SENTRY_DSN' => 'https://key@sentry.example.com/1',
      'SENTRY_ENVIRONMENT' => 'staging',
      'SENTRY_DEPLOYMENT' => 'preprod',
    }.freeze

    # Local development and CI: Sentry is off, and nothing else is needed
    it 'accepts no DSN, whatever else is set' do
      assert_nil SentrySettings.validate!({})
      assert_nil SentrySettings.validate!('SENTRY_DSN' => '', 'SENTRY_ENVIRONMENT' => 'prod')
    end

    %w[production staging development].each do |environment|
      it "accepts a DSN with the #{environment} environment and a deployment" do
        assert_nil SentrySettings.validate!(STANDARD.merge('SENTRY_ENVIRONMENT' => environment))
      end
    end

    %w[SENTRY_ENVIRONMENT SENTRY_DEPLOYMENT].each do |name|
      it "rejects a DSN without #{name}, naming it" do
        error = assert_raises(ArgumentError) { SentrySettings.validate!(STANDARD.except(name)) }

        assert_includes error.message, name
      end
    end

    it 'names both when neither is set' do
      error = assert_raises(ArgumentError) { SentrySettings.validate!(STANDARD.slice('SENTRY_DSN')) }

      assert_includes error.message, 'SENTRY_ENVIRONMENT and SENTRY_DEPLOYMENT'
    end

    it 'checks a browser DSN on its own the same way' do
      assert_raises(ArgumentError) do
        SentrySettings.validate!('SENTRY_BROWSER_DSN' => 'https://key@sentry.example.com/2')
      end
    end

    # A deployment name where entrypoint.sh's bridge did not translate it
    %w[prod preprod dev test].each do |environment|
      it "rejects the environment #{environment.inspect}, naming it" do
        error = assert_raises(ArgumentError) do
          SentrySettings.validate!(STANDARD.merge('SENTRY_ENVIRONMENT' => environment))
        end

        assert_includes error.message, environment.inspect
      end
    end
  end

  describe 'SentrySettings.configure' do
    before do
      @config = Sentry::Configuration.new
      SentrySettings.configure(@config)
    end

    it 'names the release after the repository' do
      assert_equal "ukhpi@#{Version::VERSION}", @config.release
    end

    it 'reports errors only, with no tracing or profiling' do
      assert_nil @config.traces_sample_rate
      assert_nil @config.profiles_sample_rate
    end

    it 'does not report bad requests' do
      assert_includes @config.excluded_exceptions, 'BadRequestError'
    end

    # Data API failures are handled as 503 and 504 (#700); ops hear from the api_* alerts
    {
      'an API 5xx' => DataServicesApi::ServiceException.new('Service Unavailable', 503),
      'an unreadable API response' => DataServicesApi::ServiceException.new('unexpected response', 200),
      'an API connection failure' => Faraday::ConnectionFailed.new('Connection refused'),
      'an API timeout' => Faraday::TimeoutError.new('timeout'),
    }.each do |description, exception|
      it "does not report #{description}" do
        refute @config.exception_class_allowed?(exception)
      end
    end

    it 'reports an API 4xx, which means ukhpi sent a bad query' do
      assert @config.exception_class_allowed?(ApiQueryError.new('Data API rejected the query (400)'))
    end

    it 'reports an API 4xx raised the way DataService raises it, without its cause' do
      exception = begin
        Object.new.extend(DataService).classify_api_errors do
          raise DataServicesApi::ServiceException.new('Bad Request', 400)
        end
      rescue ApiQueryError => e
        e
      end

      assert_nil exception.cause
      assert @config.exception_class_allowed?(exception)
    end

    it 'reports an unrelated exception' do
      assert @config.exception_class_allowed?(NoMethodError.new("undefined method 'foo'"))
    end
  end
end
