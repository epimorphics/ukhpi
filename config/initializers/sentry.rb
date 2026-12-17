Rails.application.reloader.to_prepare do
  Sentry.init do |config|
    # https://docs.sentry.io/platforms/ruby/configuration/options/#breadcrumbs-logger
    config.breadcrumbs_logger = %i[sentry_logger monotonic_active_support_logger http_logger]
    # * The DSN tells the SDK where to send events.
    # ! By default, events will be sent to Sentry in all environments.
    # ! If you don't want to send events in a specific environment,
    # ! you can unset the SENTRY_DSN [SENTRY_API_KEY] variable in that environment.
    config.dsn = ENV.fetch('SENTRY_API_KEY', nil)
    # ! Only report errors in these environments:
    config.enabled_environments = %w[production prod preprod dev]
    # ! Ignore exceptions that are not useful to us
    config.excluded_exceptions += [
      'ActionController::BadRequest',
      'ActionController::RoutingError',
      'ActiveRecord::RecordNotFound',
      # Selections the user got wrong, answered with a 400: there is nothing to fix
      # in the code, and http_server_requests_total already counts them. Not their
      # parent ApplicationRequestError, so that a subclass mapped to another status
      # isn't excluded by accident.
      'BadRequestError',
    ]
    # * Set the environment name from the SENTRY_ENVIRONMENT configuration value
    config.environment = ENV.fetch('SENTRY_ENVIRONMENT', Rails.env)
    # The SDK's own diagnostics, not what is reported to Sentry: that is decided
    # by `excluded_exceptions` and the sample rates below. sentry-rails gives the
    # SDK a copy of Rails.logger, so without its own level these would follow
    # LOG_LEVEL and put Sentry's internals in the application log whenever we
    # turn on DEBUG to look at the app. Raise to `debug` to see why Sentry did or
    # did not send an event.
    config.sdk_logger.level = ENV.fetch('SENTRY_LOG_LEVEL', 'warn').to_sym
    # * Set the release version to the current version
    config.release = Version::VERSION
    # ! Sentry recommends adjusting this value in production hence the ternary operator.
    # * Set traces_sample_rate to 1.0 to capture 100% of transactions for tracing.
    config.traces_sample_rate = Rails.env.development? ? 1.0 : 0.1
    # ! Sentry recommends adjusting this value in production hence the ternary operator.
    # * Set profiles_sample_rate to profile 100% of sampled transactions.
    config.profiles_sample_rate = Rails.env.production? ? 1.0 : 0.1
  end

  # * Set additional tags for the Sentry event to allow for better filtering in the Sentry UI
  # ? These tags are set in either a local .env file or the instance configuration
  # ! `.compact!` removes any nil values from the sentry_tags hash before setting the tags
  sentry_tags = {
    'band' => ENV.fetch('SENTRY_BAND', nil),
    'enabled' => ENV.fetch('SENTRY_ENABLED', nil),
    'hostname' => ENV.fetch('SENTRY_HOSTNAME', nil),
  }.compact!
  # * Set the tags in the Sentry event with remaining values but only if there are any
  sentry_tags&.each { |k, v| Sentry.set_tags(k.to_s => v) }
end
