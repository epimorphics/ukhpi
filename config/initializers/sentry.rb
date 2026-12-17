# Sentry reports only where a DSN is set: deployed environments, never local
# development or CI. See https://github.com/epimorphics/internal/wiki/Sentry
#
# Deployments set up before that standard set SENTRY_API_KEY and put their own
# name in SENTRY_ENVIRONMENT. entrypoint.sh translates those before Rails starts,
# so this file sees only the standard variables.
module SentrySettings
  ENVIRONMENTS = %w[production staging development].freeze

  EXCLUDED_EXCEPTIONS = [
    'ActionController::BadRequest',
    'ActionController::RoutingError',
    'ActiveRecord::RecordNotFound',
    # Selections the user got wrong, answered with a 400: there is nothing to fix
    # in the code, and the request metrics already count them. Not their parent
    # ApplicationRequestError, so that a subclass mapped to another status isn't
    # excluded by accident.
    'BadRequestError',
    # Data API failures, answered with a 503 or 504 (see `rescue_responses` in
    # config/application.rb): nothing in ukhpi to fix, and ops hear about them
    # from the api_* alerts. An API 4xx is re-raised as ApiQueryError, which is
    # reported. It is raised without this ServiceException as its `cause`, since
    # Sentry checks causes against this list too.
    'DataServicesApi::ServiceException',
    'Faraday::ConnectionFailed',
    'Faraday::TimeoutError',
  ].freeze

  # Fails the boot when a DSN is set without the environment and deployment, or
  # with an environment name that is not one of the three, so a misconfigured
  # deployment is noticed when it is deployed rather than as a stray name in
  # Sentry months later. The browser's DSN counts too: the standard has the
  # server pass the browser its settings.
  def self.validate!(env)
    return if env['SENTRY_DSN'].blank? && env['SENTRY_BROWSER_DSN'].blank?

    missing = %w[SENTRY_ENVIRONMENT SENTRY_DEPLOYMENT].reject { |name| env[name].present? }
    raise ArgumentError, "A Sentry DSN is set, so #{missing.join(' and ')} must be set too" if missing.any?

    environment = env['SENTRY_ENVIRONMENT']
    return if ENVIRONMENTS.include?(environment)

    raise ArgumentError,
          "SENTRY_ENVIRONMENT must be one of #{ENVIRONMENTS.join(', ')}, not #{environment.inspect}"
  end

  # What this app reports and how, whatever the deployment. The tests configure
  # Sentry with this too, without a DSN.
  def self.configure(config)
    # https://docs.sentry.io/platforms/ruby/configuration/options/#breadcrumbs-logger
    config.breadcrumbs_logger = %i[sentry_logger monotonic_active_support_logger http_logger]
    config.excluded_exceptions += EXCLUDED_EXCEPTIONS
    # The SDK's own diagnostics, not what is reported to Sentry. sentry-rails
    # gives the SDK a copy of Rails.logger, so without its own level these would
    # follow LOG_LEVEL and put Sentry's internals in the application log whenever
    # we turn on DEBUG to look at the app. Raise to `debug` to see why Sentry did
    # or did not send an event.
    config.sdk_logger.level = ENV.fetch('SENTRY_LOG_LEVEL', 'warn').to_sym
    # Errors only: no traces_sample_rate or profiles_sample_rate (see the wiki)
    config.release = "ukhpi@#{Version::VERSION}"
  end
end

SentrySettings.validate!(ENV)

if ENV['SENTRY_DSN'].present?
  # Inside to_prepare because the release comes from an autoloaded constant
  Rails.application.reloader.to_prepare do
    Sentry.init do |config|
      config.dsn = ENV.fetch('SENTRY_DSN')
      config.environment = ENV.fetch('SENTRY_ENVIRONMENT')
      SentrySettings.configure(config)
    end
    Sentry.set_tags(deployment: ENV.fetch('SENTRY_DEPLOYMENT'))
  end
end
