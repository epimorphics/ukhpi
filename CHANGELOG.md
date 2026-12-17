# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic
Versioning](https://semver.org/spec/v2.0.0.html).

## Unreleased

## [2.4.6] - 2026-12-17

### Changed

- Yarn is updated to 4.19.0, up from 4.18.0.
- `data_services_api` is updated to 2.2.0, up from 2.1.0, and the `Gemfile` now
  requires `~> 2.2`. 2.2.0 also sends the shared `upstream_api` events that the
  `epimetrics_rails` gem records metrics from. ukhpi doesn't use that gem yet, so
  no metric or log changes.
- Server-side Sentry follows the
  [Sentry standard](https://github.com/epimorphics/internal/wiki/Sentry): it
  reports only where `SENTRY_DSN` is set, with `SENTRY_ENVIRONMENT` one of
  `production`, `staging` or `development`, and the deployment's own name in a
  `deployment` tag. The app fails to start if a DSN is set without them. The
  release is `ukhpi@<version>`. Errors only: request tracing and profiling are
  no longer sent, and the `band`, `enabled` and `hostname` tags are gone.
  Deployments need no change: `entrypoint.sh` translates `SENTRY_API_KEY` and
  the old `SENTRY_ENVIRONMENT` values. Browser-side Sentry is unchanged.

### Fixed

- Invalid compare dates are rejected as bad requests, while application faults in compare and browse
  are reported as internal errors (#715).
- A request for the compare print view in a format other than HTML, such as
  `compare.csv?…&print=true`, gets a 406 instead of a 500, and makes no API
  query (#714).
- A data API failure returns `503 Service Unavailable` (`504 Gateway Timeout`
  for a timeout) instead of a 500. This covers an API 5xx, an unreadable API
  response, and a connection or TLS failure. A 4xx from the API means ukhpi
  sent a bad query, so it is re-raised as `ApiQueryError` and stays a 500
  (#700).
- A 503 or 504 shows a "Data service unavailable" page, saying the statistics
  service is temporarily unavailable, instead of "Application error", which
  blamed ukhpi and asked users to report it (#719).

### Ops

- Faults previously hidden as bad requests on compare and browse now return 500 and raise
  `ApplicationInternalError` (#715).
- Non-HTML requests for the compare print view no longer count in
  `internal_application_error` or raise `ApplicationInternalError` (#714).
- A data API outage now raises only the API alerts (`APIServiceException`,
  `APIConnectionError`), not `ApplicationInternalError` as well.
  `internal_application_error` counts only 500s; an API 4xx is still one, as
  `ApiQueryError`. No metric or label has changed (#700).
- Data API failures (an API 5xx, an unreadable response, a connection failure
  or a timeout) are no longer sent to Sentry: ops hear about them from the API
  alerts. An API 4xx, as `ApiQueryError`, still is (#717).

## [2.4.5] - 2026-12-09

### Changed

- The Docker image is built on Ruby 3.4.13, Alpine 3.25, Node 26 and Bundler
  4.1.0, up from Ruby 3.4.12, Alpine 3.24, Node 24 and Bundler 4.0. Node 26
  no longer bundles Corepack; the `Dockerfile` already installs it from npm,
  and the README's setup steps now do too.
- Updated Ruby gems within their existing version constraints, including Rails
  8.1.4.1, Puma 8.2.0 and `prometheus-client` 5.0.0 (drops Ruby < 3.3; no
  change to the metrics it exposes).
- `data_services_api` 2.1.0 lowers the default API connection timeout from
  600 to 120 seconds per attempt, so a stuck API call now holds a Puma thread
  for about 6 minutes rather than 30. It also raises `ServiceException` for a
  response that isn't the expected JSON (such as an HTML maintenance page),
  so such a response is counted in `api_service_exception` and shows the
  500 error page, rather than failing later in ukhpi's own code.
- Updated JavaScript dependencies within their current major versions.

### Security

- Updated Ruby gems to clear the open Dependabot alerts: Rails 8.1.4.1
  (Action Pack, Action View, Active Storage, Active Support), `rack` 3.2.9,
  `addressable` 2.10.0, `nokogiri` 1.19.7, `loofah` 2.25.3,
  `rails-html-sanitizer` 1.7.2, `crass` 1.0.9, `msgpack` 1.8.7 and
  `websocket-driver` 0.9.2.
- Updated JavaScript dependencies to clear open alerts: `dompurify` 3.5.1
  (`SAFE_FOR_TEMPLATES` bypasses), `terser` 5.51.4 (source map
  `sourcesContent` leak), and, as transitive build-time dependencies,
  `cross-spawn` 7.1.2, `undici` 8.14.1 and `picomatch` 2.3.2.

## [2.4.4] - 2026-10-27

### Changed

- The Docker image is built on Ruby 3.4.12 and Alpine 3.24, up from Ruby 3.4.9
  and Alpine 3.23, to pick up their security and bug fixes. The Alpine version
  is now set only in the `Dockerfile`; the `Makefile` no longer overrides it.

### Security

- Updated JavaScript dependencies to clear the open Dependabot alerts:
  - `postcss` to 8.5.31: a CSS `sourceMappingURL` comment could read arbitrary
    `.map` files.
  - `d3-color` to 3.1.0, forced through a resolution under the d3 v1/v2
    modules: ReDoS when parsing colour strings.
  - `query-string` to 10.0.0, which no longer depends on
    `decode-uri-component` (denial of service on malformed percent-encoding).
    The URLs it builds are unchanged.
  - `js-yaml` 4.x to 4.3.2, forced through a resolution (build-time only):
    quadratic CPU use on crafted merge keys.
  - `vite` 7.3.6 to 7.3.7 and `follow-redirects` 1.16.0 to 1.16.1, from
    Dependabot.

### Fixed

- Requests with selections the app does not recognise, such as an unknown theme
  or location, are no longer reported to Sentry. They are answered with a 400,
  so there is nothing to fix in the code, but since 2.4.0 each one had been
  reported as a `BadRequestError`: over 8,000 events in a month, using the
  error quota. They are still counted by `http_server_requests_total` with
  `code="400"`
  [#706](https://github.com/epimorphics/ukhpi/issues/706).

## [2.4.3] - 2026-10-16

### Changed

- Data API log entries now follow the logging standard. Failures are logged at
  WARN rather than ERROR, so a request that fails because of the API has one
  ERROR entry, its completed entry. The call is described in `upstream_*`
  fields: `upstream_url` (the API's address), `upstream_method`,
  `upstream_path`, `upstream_status` and `upstream_time`. Messages are plain
  sentences that include the method, path, status and time in seconds, such as
  `API returned an error for GET /landregistry/id/ukhpi?… (status 503,
  0.012s)`. A connection failure no longer reports a status, since no response
  arrived
  [#699](https://github.com/epimorphics/ukhpi/issues/699),
  [#696](https://github.com/epimorphics/ukhpi/issues/696). **Ops:** Kibana
  searches on `log_status`, `log_path` or `log_request_time` for API entries
  should use the `log_upstream_*` fields instead. No metric, label or alert
  has changed.

### Fixed

- The location search no longer stops updating its suggestions when the search
  text contains characters such as `(` or `*`. The text was read as a regular
  expression, so these characters raised a JavaScript error on every keystroke;
  it is now matched literally
  [#500](https://github.com/epimorphics/ukhpi/issues/500).

## [2.4.2] - 2026-10-13

### Changed

- The app now runs on the Rails 8.1 framework defaults (`config.load_defaults
  8.1`). Until now it had never loaded any, so it ran on the oldest default for
  every setting. Visible effects: responses send `X-XSS-Protection: 0` and no
  longer send `X-Download-Options`; HTML pages send a `Link` header preloading
  the application script and stylesheets; the session cookie is `SameSite=Lax`
  and is encrypted differently, so cookies issued before the upgrade are
  discarded (they hold only a CSRF token and flash messages); the location
  search form no longer adds `utf8=✓` to its URLs; JSON responses no longer
  escape `<`, `>` and `&`; and YJIT is enabled in production, which is faster
  but uses more memory
  [#658](https://github.com/epimorphics/ukhpi/issues/658).

### Removed

- The Internet Explorer 8 shims (`html5shiv`, `es5-shim`, `es5-sham` and a
  global `lodash`, loaded from CDNs inside an `[if lt IE 9]` comment) are no
  longer included in the page head. No version of Internet Explorer runs the
  application's JavaScript, which is loaded as a module
  [#658](https://github.com/epimorphics/ukhpi/issues/658).

### Fixed

- Downloads requested without a `User-Agent` header, as scripts and some bots
  do, now succeed instead of returning a 500 error. The header was only read to
  apply a workaround for Internet Explorer 6 to 8, which has been removed: every
  client now gets the file's real `Content-Type` (`text/csv` or
  `application/json`) and no longer the IE-only `text/plain`, `Pragma`,
  `Cache-Control` and `Expires` headers
  [#689](https://github.com/epimorphics/ukhpi/issues/689).

## [2.4.1] - 2026-10-09

### Changed

- The `internal_application_error` Prometheus counter's `message` label is now a
  short generic description naming the exception class and the action that
  raised it, such as `Unhandled NoMethodError in print#show`, rather than the
  full error message. Messages can carry user input and made a new time series
  per distinct error; they remain in the logs and Sentry. The label keeps its
  name, so the existing alert rule and its message template work unchanged
  [#677](https://github.com/epimorphics/ukhpi/issues/677).

### Fixed

- Printing a data table from a link without a theme, or with single-valued `thm`,
  `in` or `st` params (`thm=property_type` rather than `thm[]=property_type`), now
  shows the table instead of a 500 error. The default themes included `volume`,
  which is not a theme, and single values were silently replaced by the defaults
  [#675](https://github.com/epimorphics/ukhpi/issues/675).
- Print, download, compare and browse-edit requests that name an indicator,
  statistic, theme, location or date we don't recognise now get a 400 page saying
  what wasn't understood, instead of a 500 error. Download files fall back to the
  region URI for a region missing from the location table
  [#676](https://github.com/epimorphics/ukhpi/issues/676).
- Links containing the theme `volume`, which older versions of the app generated
  in their own show/hide-theme links, still work: `volume` is ignored rather than
  rejected as an unrecognised theme
  [#687](https://github.com/epimorphics/ukhpi/issues/687).
- An unsupported or empty `lang` param (such as `?lang=en\` or `?lang=`) is now
  ignored, and the page is shown in the browser's preferred language or English,
  instead of a plain-text 500 error
  [#678](https://github.com/epimorphics/ukhpi/issues/678).
- A request whose query string or form body can't be parsed, such as a link
  containing an unescaped `%%_subscriberKey%%`, now gets the 400 error page.
  Previously the error page failed in the same way and Rails returned its
  plain-text "500 Internal Server Error" fallback
  [#679](https://github.com/epimorphics/ukhpi/issues/679).

## [2.4.0] - 2026-10-06

### Changed

- The Sentry SDK's own diagnostics now have their own log level, `SENTRY_LOG_LEVEL`
  (default `warn`), instead of following `LOG_LEVEL`. Running the app at `debug` no
  longer fills the log with Sentry's tracing and exclusion messages. What is
  reported to Sentry is unchanged
  [#669](https://github.com/epimorphics/ukhpi/issues/669).
- Upgraded `epilog_rails` to 0.3.0. Request log entries now record the path the
  client requested rather than the internal error page path Rails re-dispatches
  to, so a 404 logs `/app/ukhpi/bruwse` instead of `/app/ukhpi/404`, and the
  messages lead with the request: `GET /app/ukhpi/bruwse handled by
  ErrorsController#show (404) in 0.047s`
  [#668](https://github.com/epimorphics/ukhpi/issues/668).
- Restricted the E2E workflow to pre-production, updated GitHub Actions versions,
  added a warning against concurrent deploys, and consolidated the README environment, credentials and
  observability documentation
  [frontend-backlog#114](https://github.com/epimorphics/frontend-backlog/issues/114).

### Fixed

- Fixed `CubeDataModel::DSD` resolving only by accident of load order. Its
  Zeitwerk acronym is now declared in `config/initializers/inflections.rb`
  instead of inside the file it names
  [#641](https://github.com/epimorphics/ukhpi/issues/641).
- Fixed `config.action_dispatch.show_exceptions` in the test environment, which
  was using the boolean form removed in Rails 8.0, silently swallowing
  controller exceptions [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Fixed `I18n.locale` leaking out of the Welsh grammar tests into subsequent
  tests in the same run [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Fixed error pages returning 200 OK instead of their real status, and
  unhandled exceptions rendering nothing, by moving error handling to Rails'
  `config.exceptions_app` [#656](https://github.com/epimorphics/ukhpi/issues/656).
- Fixed expected errors such as 404s being logged as `FATAL`. They are now
  recorded only by the request's completed log entry, and genuine unhandled
  exceptions are logged at `ERROR` [#644](https://github.com/epimorphics/ukhpi/issues/644).

### Changed

- Error pages can no longer be requested directly; `/500` is now a 404
  [#656](https://github.com/epimorphics/ukhpi/issues/656).
- Removed the catch-all route for unmatched paths, which now reach the 404
  page through the exceptions middleware [#656](https://github.com/epimorphics/ukhpi/issues/656).
- Replaced the bespoke `Log` module and `json_rails_logger` with `epilog_rails`,
  which logs a structured received/completed entry with a `request_id` for
  every request [#644](https://github.com/epimorphics/ukhpi/issues/644).
- Removed the per-action `Requesting …` log lines and the unused
  `AboutController` [#644](https://github.com/epimorphics/ukhpi/issues/644).
- Data API calls are now logged once, by `ApiRequestLogSubscriber` listening to
  the gem's own instrumentation, instead of by hand in each service object
  [#643](https://github.com/epimorphics/ukhpi/issues/643).
- Bumped `data_services_api` to 2.0.0, which renames its notification events to
  the `*.data_services_api` namespace
  [#643](https://github.com/epimorphics/ukhpi/issues/643).
- Errors in the application's own code no longer hide behind the landing page's
  "values are not available" message; only data API failures do
  [#643](https://github.com/epimorphics/ukhpi/issues/643).
- CI now builds Vite assets before running the Rails test suite [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Renamed the CI lint jobs to name the tool that failed [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Removed the redundant checkout step from the `setup-node` composite action [#640](https://github.com/epimorphics/ukhpi/issues/640).
- CI now builds Vite assets before running the Rails test suite [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Renamed the CI lint jobs to name the tool that failed [#640](https://github.com/epimorphics/ukhpi/issues/640).
- Removed the redundant checkout step from the `setup-node` composite action [#640](https://github.com/epimorphics/ukhpi/issues/640).

## [2.3.5]

### Fixed

- Fixed focus order of accredited statistics logo to meet WCAG visual flow standards [#619](https://github.com/epimorphics/ukhpi/issues/619).

### Changed

- Bumped `node` and `gem` dependencies within safe ranges.
- Bumped `yarn` from 4.15.0 to 4.18.0.

## [2.3.4] - 2026-07-30

### Fixed

- Fixed the Open Government Licence footer logo overlapping the licence text at high browser zoom levels by rendering it as a real `img` element and making its container's absolute positioning responsive, matching the GOV.UK template's own breakpoint [#621](https://github.com/epimorphics/ukhpi/issues/621).
- Fixed phone number and contact form links on the landing page by using symantic html[#618](https://github.com/epimorphics/ukhpi/issues/618).

## [2.3.3] - 2026-07-14

### Added

- Added log-lines to `ApiPrometheusSubscriber` on connection failure and service exception events [#614](https://github.com/epimorphics/ukhpi/issues/614).
- Added an `ApiPrometheusSubscriberTest` [#614](https://github.com/epimorphics/ukhpi/issues/614).

### Changed

- Adopted `data_services_api` 1.7.0 to pick up per-reason HTTP retry configuration (a longer, more generous retry budget for connection failures, a shorter and more conservative one for timeouts, and `Faraday::ResourceNotFound` no longer retried) [#622](https://github.com/epimorphics/ukhpi/issues/622).

## [2.3.2] - 2026-05

### Added

- Add Playwright test translation of QA specs

### Changed

- Upgraded `vite` from `^5.4.21` to `^7.0.0`; paused at v7 because `@vitejs/plugin-vue2` does not yet declare Vite 8 peer-dep support. Also fixed a silently-ignored nested `optimizeDeps` key in `vite.config.mts` [#601](https://github.com/epimorphics/ukhpi/issues/601).
- Upgraded `axios` from `^0.30.3` to `^1.16.1` [#600](https://github.com/epimorphics/ukhpi/issues/600).
- Updated `eslint`, `eslint.config`, and related dependencies to their latest versions [#596](https://github.com/epimorphics/ukhpi/issues/596).
- Updated dependencies with patch updates available [#590](https://github.com/epimorphics/ukhpi/issues/590).

## [2.3.1] - 2026-04

- Fixed an issue where front page guidance notes were not being displayed correctly
- Updated guidance notes for both English and Welsh translations [#581](https://github.com/epimorphics/ukhpi/issues/581)
- Added shared helpers for null or empty value checks in front-end code.
- Updated runtime and build dependencies as part of the 2026-01 audit.
  [#570](https://github.com/epimorphics/ukhpi/issues/570)
  - Updated Rails and Ruby dependencies for security and stability.
  - Updated front-end packages and build tooling for compatibility.
  - Reduced lodash usage in client-side utilities to simplify runtime code.
  - Split dependency update tasks to cover Node and Ruby separately.
- Updated to Ruby version 3.4.9 [[#580](https://github.com/epimorphics/ukhpi/issues/580)]
- Renamed `NAME` in Makefile to eliminate conflicts with reserved environment variables in Windows Subsystem for Linux
- Removed `glob`, an unused front-end dependency, from the build toolchain.

## [2.3.0] - 2026-02

### Added

- Added accredited official statistics logo assets in English and Welsh, with
  locale-aware selection
  [#571](https://github.com/epimorphics/ukhpi/issues/571)
- Added an accredited official statistics section to the landing page
  [#571](https://github.com/epimorphics/ukhpi/issues/571)
- Added Welsh translations for accredited official statistics section
  [#571](https://github.com/epimorphics/ukhpi/issues/571)
- Added a development helper script for local start-up
- Build-time version injection via Vite's define configuration, eliminating
  runtime HTTP requests for version lookup
- TypeScript declarations for  `__APP_VERSION__` global constant in `vite-env.d.ts`
  (based on community and documentation recommendations)
- JSDoc documentation for version utilities with type annotations and usage examples
- Enhanced Docker build logging to show `RAILS_ENV` context during asset compilation
- Copy `bin/vite` executable to production Docker stage for Rails/Vite integration
- Added bootsnap to speed up boot time by caching expensive operations

### Changed

- Refined header and footer styling for better responsiveness and consistency
- Updated cookie banner and skip link spacing for layout consistency
- Improved start-up logging for clearer server boot information
- Improved development hooks for code quality checks
- Updated browser compatibility data dependencies
- Refactored application version handling to use build-time injected
  constants instead of async HTTP requests
  - Application now uses `__APP_VERSION__` directly in browser code
  - Vite config reads version.rb at build/dev-server startup and injects version
    as constant
- Restructured version utilities: consolidated into app/javascript/lib/version.js
  (Node.js only for vite.config.mts, reads from version.rb)
- Refactored `head` markup into a reusable partial for maintainability
- Consolidate Docker environment variables into single `ENV` instruction for
  better layering
- Reinstall `Corepack` via npm for Node.js 25+ compatibility instead of relying on
  bundled version
- Simplify Yarn module installation command for clarity
- Update SPARQL documentation links to use static paths
- Set app version to cache in session storage

### Removed

- Browser-based async version fetching function and SessionStorage caching for
  obtaining the application version as it is no longer needed with build-time injection
- Unused dependency comments and outdated Corepack implementation
- Redundant `RAILS_ENV=production` from `vite:build` task (already set via ENV)
- HTTP `/version` endpoint dependency for frontend version display

### Fixed

- Restored SPARQL link to use dynamic `qonsolePath` in downloads
- Vue Router path matching failure caused by improper `root_path` normalisation
  by removing trailing slashes if they exist

## [2.2.2] - 2025-11

### Changed

- Updated Rails framework and dependency gem versions to address security
  vulnerabilities and improve stability
  [#522](https://github.com/epimorphics/ukhpi/issues/522)
- Reorganized and documented Gemfile structure with functional grouping for
  improved maintainability
- Updated Sentry error tracking dependencies and configuration to their SDK v6
  standards
- Upgraded Faraday HTTP client libraries and middleware to v2.13+
- Enhanced RuboCop linting configuration with Capybara support and improved code
  style rules
- Refactored application configuration by removing deprecated settings and
  improving environment variable handling
- Improved Makefile with modular asset build tasks for better maintainability
- Standardized code style across all Ruby files by removing inline RuboCop
  disables and frozen string literal comments
- Adjusted test logging to respect log level and reduce logs displayed unless
  system is being debugged

### Fixed

- Corrected Sentry sample rate and profiling configuration logic
- Improved Gemfile dependency presence checks to prevent errors with blank
  environment variables
- Fixed spacing and operator usage issues across codebase for Ruby style
  compliance

## [2.2.1] - 2025-08

### Changed

- Bumped core `rails` framework from 8.0.2 to 8.0.2.1 along with all associated
  modules and dependencies
- Updated `rubocop-rails` to 2.33.3 and `rubocop` to 1.80.1, including minor
  dependency updates (`regexp_parser`, `unicode-display_width`)
- Upgraded `puma` and `spring` to their latest patch versions
- Refreshed `linter`, `rack`, and utility library dependencies

## [2.2.0] - 2025-08

### Changed

- Updated node and Ruby versions for compatibility
- Simplified environment variable management
- Refactored app mounting and Sentry integration

### Removed

- Outdated files and settings are now deleted

### Added

- Enhanced Docker checks with version info are now present in the Dockerfile

### Fixed

- Set static Node version in Docker

## [2.1.2] - 2025-06

### Changed

- Improved Google Analytics implementation
  - Loads scripts asynchronously for better performance
  - Removed legacy script inclusion from views

### Added

- Post-commit and modify pre-push git hooks
- Docker build checks in git hooks

## [2.1.1] - 2025-04

### Changed

- Update Data Services Api gem version to include update for ticket in Dev and
  PreProd [#493](https://github.com/epimorphics/ukhpi/issues/493)

## [2.1.0] - 2025-04

### Changed

- Updated layout template HTML lang attributes for I18n support
- Updated changelog for local authority geography - Welsh translation
- Updated the README to include the new `make locations` target information
- Updated the `makefile` to include the new `locations` target for running the
  rake task to update the locations data in the application
- Updated changelog for local authority GSS Codes - English translation
- Updated UK features data to use 2025 version
- Changed GSS code for Sheffield from E08000019 to E08000039
- Changed GSS code for Barnsley from E08000016 to E08000038
- Changed GSS code for Northern Ireland from N92000001 to N92000002

### Added

- New GeoJSON data for 2025 geographies

## [2.0.3] - 2025-04

### Changed

- Updated Data Services Api gem version to include update for ticket in Prod
  instance [#493](https://github.com/epimorphics/ukhpi/issues/493)

## [2.0.2] - 2025-03

### Added

- Implemented local config files and updated .gitignore appropriately
- Logging for request parameters and path
- `development` environment configuration for `dotenv` gem
- `dotenv` gem for environment variable management
- Menu jump link translations for both English and Welsh
- `sr-only` class to the menu jump link for screen reader support
- Pre-commit and pre-push hooks are now available to use if wanted
  - Pre-commit hook to run Rubocop on staged Ruby files
  - Pre-push hook to run Rails tests before pushing
- Dynamic `LOG_LEVEL` env variable is now set in ruby environment configs
  - Defaults to `debug` in development and `info` in production/test

### Changed

- Updated request logging to include path and parameters more clearly
- Improved error logging in query execution
- Improved `request_time` logging format to show seconds and milliseconds
- Error rendering in development mode is now switchable
- Updated Sentry configuration and tagging to include tags for better tracking
  and filtering in Sentry
- Updated workflow versions to v2
  - Changed publish job to use version 2 of the publish workflow
  - Updated deploy job to reference version 2 of the deploy workflow
- Refactored logging parameter handling
  - Changed how `params` are extracted from fields
  - Simplified presence check for `params`
- Updated menu jump link to be more accessible
- Refactored code to prevent MUTATION reinitialisation if already set
- Updated the test suite with rubocop linting recommendations
- Updated pre-push githook to call a single `make test` command instead of
  triggering both unit tests and system tests separately
- Implemented deprecation warning for `to_time` behaviour change and set
  `to_time_preserves_timezone` to `:zone` to preserve system timezone
- Applied recommended linting corrections from Rubocop
- Updated the logging to utilise a call-flow diagram to display the sequence of
  messages that are sent between the app and the api
  [#478](https://github.com/epimorphics/ukhpi/issues/478)
- Updated visibility and search input types
  - Added conditional class for hiding elements in non-dev environments
  - Changed text fields to search fields for better UX
  - Cleaned up HTML structure for improved readability
- Changed time measurement from microseconds to milliseconds in the main query
  method
- Updated the rails gem and dependencies to v8.0.1 alongside other minor gem
  updates including test gems for better compatibility
- Enhanced Sentry logging on both Rails and VUE/JS implementations

### Fixed

- Resolved Error handling in the landing, browse, and compare pages to ensure
  that the correct error message is displayed to the user when an error occurs
  [#465](https://github.com/epimorphics/ukhpi/issues/465)
  - Added error raising for date parsing failures by returning the error to the
    application as well as logging the error message to the logs

### Removed

- Duplicated gem entry is no longer

## [2.0.1] - 2025-01

### Changed

- Refactored UI code to use if/elsif/else in error page responses to ensure a
  message is displayed at all times no matter what status is passed in as per
  best practices
- Updated the `ApplicationController` to handle each error status appropriately
  as well as ensure that the `instrument_internal_error` method is called when
  an internal error is raised
- Updated the `instrument_internal_error` method to replace the
  `maybe_report_to_sentry` method while reporting internal errors to the
  Prometheus metrics only when necessary
- Improved error metrics reporting to ensure that logging always happens with
  the appropriate severity depending on the exception status while reducing the
  types of errors that can trigger an error metric and therefore a notification
  in slack [#149](https://github.com/epimorphics/hmlr-linked-data/issues/149)

### Fixed

- Refactored casting long strings to `Date`, `Time` or `DateTime` in Ruby 3.1.0

### Removed

- Eliminated ustom error handling by deleting the `ExceptionsController` and the
  `exceptions` initialiser

## [2.0.0] - 2024-11

### Changed

- Updated all gems by regenerating `Gemfile.lock`
  - Upgraded alpine to `3.20`
  - Upgraded node to `20.12.2`
  - Upgraded rails to `7.2.2`
  - Upgraded ruby to `3.3.5`

---
<!-- Versions below this point use legacy changelog format -->

## 1.8.0 - 2024-10

- (Dan) Updates ruby version to 2.7.8 and alpine version to 3.16
  [GH-455](https://github.com/epimorphics/ukhpi/issues/455)

## 1.7.6 - 2024-10

- (Jon) Split the error logging into it's own method as well as adjusted the
  logged message to be either the response message or the response status
- (Jon) Renamed `render_error` method to `handle_error`
- (Jon) Set the Internal Error Instrumentation to an `unless` statement to
  ensure the application does not report internal errors to the Prometheus
  metrics when the error is a 404 thereby reducing the noise in the Slack alerts
  channel

## 1.7.5 - 2024-09

- (Jon) Created a `local` makefile target to allow for local development without
  asset compilation
- (Jon) Updated the puma-stats to display in the footer while in development
  [GH-449](https://github.com/epimorphics/ukhpi/issues/449)
- (Jon) Updated the application exceptions controller to instrument the
  `ActiveSupport::Notifications` for internal errors albeit this is not
  currently in use in the application
  [GH-449](https://github.com/epimorphics/ukhpi/issues/449)
- (Jon) Updated `config/initializers/prometheus.rb` to include the `Middleware
  instrumentation` fix for the 0 memory bug by notifying Action Dispatch
  subscribers on Prometheus initialise
  [GH-449](https://github.com/epimorphics/ukhpi/issues/449)
- (Jon) Updated `config/puma.rb` to include metrics plugin and port information
  for the metrics endpoint as environment variable, with default, to enable
  running multiple sibling HMLR apps locally if needed without port conflicts
  [GH-449](https://github.com/epimorphics/ukhpi/issues/449)
- (Dan) Updates Welsh translation to the official Welsh translation
  [GH-435](https://github.com/epimorphics/ukhpi/issues/435)
- (Jon) Moved all mirrored configuration settings from individual environments
  into the application configuration to reduce the need to manage multiple
  sources of truth
- (Jon) Actioned all of the outstanding updates contained within the dependabot
  #443 PR as well as all updates implemented via yarn upgrade-interactive thus
  bringing the application to the highest level of update available at this time
  [GHD-443](https://github.com/epimorphics/ukhpi/pull/443)
- (Jon) Swapped the `action_dispatch` subscriber for `action_controller` to
  allow the `memory_used_mb` and `process_threads` metrics to report correctly
  (Dan) Updates the property table ui so the label is clickable
- (Dan) Replaces the buttons for checkboxes on the property tables
  [GH-431](https://github.com/epimorphics/ukhpi/issues/431)
- (Jon) Exposed `instrument_internal_error(exception)` metric to the
  `ExceptionsController` to provide a count of internal errors
  [GH-142](https://github.com/epimorphics/hmlr-linked-data/issues/142)
- (Jon) Added puma.stats to footer template in development environment only,
  again as per the approach in the [`LR_Common_Styles`
  gem](https://github.com/epimorphics/lr_common_styles/releases/tag/1.9.6)
- (Jon) Adjusted footer `link_to` helpers to only appending the lang parameter
  to the url only if it exists for "internal" links as per the approach in the
  [`LR_Common_Styles`
  gem](https://github.com/epimorphics/lr_common_styles/releases/tag/1.9.6)
- (Jon) Adjusted fix for visual contrast in the location selection menu via
  additional styling and updated 3rd-party element use specific to ticket
  [GH-408](https://github.com/epimorphics/ukhpi/issues/408) alongside adding
  missing aria-attributes required for assisted use
- (Jon) Implements revised approach to page titles mirrored on other suite apps,
  as well as fixes white space typo in some concatenated page titles
- (Jon) Added `process_threads` guage to prometheus metrics alongside isolating
  thread counts to specific status' as per the Rails thread documentation as
  well as updating the approach to resolve
  [GH-142](https://github.com/epimorphics/hmlr-linked-data/issues/142)
- (Jon) Excluded prometheus metrics from the testing environment to reduce noise
  in the logs
- (Jon) Added `puma-metrics` gem to provide base metrics for the Puma web server
- (Jon) Updated .rubocop.yml primarily reorganising the rules alphabetically as
  well as adding `CountAsOne` to both `Metrics/ClassLength` and
  `Metrics/MethodLength`; includes files with removed earlier disabling of said
  rules!
- (Jon) Updated `.gitignore` to include ignoring byebug history as well as sets
  the tmp directory ignore to be anywhere, not just at the project root
- (Bogdan) Fixed a bug where CSS was being applied to the wrong element
  [GH-412](https://github.com/epimorphics/ukhpi/issues/412)
- (Bogdan) Fixed type in aria-label text
  [GH-416](https://github.com/epimorphics/ukhpi/issues/416)
- (Dan) Adds message for screenreaders for guidance on how to use tables
  [Gh-405](https://github.com/epimorphics/ukhpi/issues/405)
- (Dan) Fixed aria-label in compare locations form
  [GH-416](https://github.com/epimorphics/ukhpi/issues/416)
- (Dan) Adds `aria-label` link attributes on the about page to SPARQL link
  [GH-413](https://github.com/epimorphics/ukhpi/issues/413)
- (Bogdan) Fixed a bug where CSS was being applied to the wrong element
  [GH-412](https://github.com/epimorphics/ukhpi/issues/412)
- (Bogdan) Fixed type in aria-label text
  [GH-416](https://github.com/epimorphics/ukhpi/issues/416)
- (Bogdan) Fixed a duplicate character bug when selecting dates
- (Bogdan) Added page titles for each individual view
  [GH-409](https://github.com/epimorphics/ukhpi/issues/409)
- (Bogdan) Set correct values for `aria-label` link attributes on the about page
  [GH-413](https://github.com/epimorphics/ukhpi/issues/413)
- (Bogdan) Increased contrast for compare location dropdowns
  [GH-412](https://github.com/epimorphics/ukhpi/issues/412)
- (Bogdan) Increased contrast for search location results, as well as when they
  are being focused [GH-412](https://github.com/epimorphics/ukhpi/issues/412)
- (Bogdan) CSS Refactoring
- (Bogdan) Fixed a bug where CSS was applied to the wrong element, causing
  search location results to be displayed incorrectly
- (Bogdan) Increased focusable area for close button on modal and hide graph
  button [GH-411](https://github.com/epimorphics/ukhpi/issues/411)
- (Bogdan) Increased contrast for search location input and map elements, as
  well as all modal buttons
  [GH-408](https://github.com/epimorphics/ukhpi/issues/408)
- (Bogdan) Increased contrast of modal warning message
  [GH-407](https://github.com/epimorphics/ukhpi/issues/407)
- (Bogdan) Increased contrast for modal close button and body
  [GH-407](https://github.com/epimorphics/ukhpi/issues/407)
- (Bogdan) Landing page links should now be more visible
  [GH-406](https://github.com/epimorphics/ukhpi/issues/406)
- (Bogdan) Added alt text to application logo
  [GH-404](https://github.com/epimorphics/ukhpi/issues/404)

## 1.7.4 - 2024-05-01

- (Jon) Updated print presenter to use
  [`.try(:first)`](https://apidock.com/rails/Object/try) which resolves by
  returning `nil` without failing if the requested element does not have the
  method `.first`, i.e. is empty or nil
  [GH-396](https://github.com/epimorphics/ukhpi/issues/396)
- (Jon) Updated the print template to include the Google Analytics tracking
  script for the print page as well as importing shared header content for
  unification of presentation
- (Jon) Minor tweaks to the Makefile to remove duplicate variables (`SHORTNAME`)
  as well as introducing new targets for `check` and `local` for streamlined
  development tasks

## 1.7.3 - 2024-03-15

- (Jon) Updated puma.rb configuration to accept both `RAILS_MIN_THREADS` and
  `RAILS_MAX_THREADS` environment variables to allow a more flexible
  configuration for the application to run in different environments.
  [GH-143](https://github.com/epimorphics/hmlr-linked-data/issues/143)
- (Jon) Updated the UKHPI contact form links to point to the new contact form
  page; both the English and Welsh versions
  [GH-135](https://github.com/epimorphics/hmlr-linked-data/issues/135)
- (Jon) Update to add `www` to the ONS url links on the landing page
  [GH-133](https://github.com/epimorphics/hmlr-linked-data/issues/133)

## 1.7.1 - 2023-06-23

- (Jon) Updated the `data_service_api` gem to the latest 1.4.1 patch release
  version.
- (Jon) Updated the `json_rails_logger` gem to the latest 1.0.3 patch release
  - Also includes minor patch updates for other gems, please see the
  `Gemfile.lock` for details.

## 1.7.0 - 2023-06-22

- (Jon) Added `NoMethodError` rescue clause set to `debug` level to reduce
  logging noise in production as this should be caught in development and test
  environments.
- (Jon) Improved logging by using blocks instead of strings as Ruby has to
  evaluate these strings, which includes instantiating the somewhat heavy String
  object and interpolating the variables, and which takes time. Therefore, it's
  recommended to pass blocks to the logger methods, as these are only evaluated
  if the output level is the same or included in the allowed level (i.e. lazy
  loading).
  [Documentation](http://guides.rubyonrails.org/debugging_rails_applications.html#impact-of-logs-on-performance)
- (Jon) Removed sentry logging from dev instance
- (Jon) Improved logging status with allowance for the differences between 400
  and 500 errors handled by the same method.
- (Jon) Improved Javascript asset delivery by adding `defer` to the script tags.
  If the defer attribute is set, it specifies that the script is downloaded in
  parallel to parsing the page, and executed after the page has finished
  parsing.
- (Jon) Resolves error level reported to match logs where the logging was
  reporting 400 instead of 500
- (Jon) Improved webpacker setup to match newer applications
- (Jon) Improved logging in perform_query method by combining generated logs
  into single log for better message
- (Jon) Resolves rubocop OpenStruct warning
- (Jon) Now uses the proper logging level as well as provides more details to
  the logs for the `json_rails_logger` gem
- (Jon) Refactored cache control - resolves
  [GH-114](https://github.com/epimorphics/hmlr-linked-data/issues/114)
- (Jon) Updated header links to apply the appropriate language to the root link
- (Jon) Updated errors reported as `info` level to `error` level - also resolves
  the `DEBUG level logs seen in production` issues on this file.
- (Jon) Updated the `data_service_api` gem to the latest 1.4.0 minor release
  version.
  - Also includes minor patch updates for other gems, please see the
  `Gemfile.lock` for details.

## 1.6.3 - 2023-06-07

- (Jon) Updated the `json_rails_logger` gem to the latest 1.0.1 patch release.
  - Also includes minor patch updates for gems, please see the `Gemfile.lock`
  for details.

## 1.6.2 - 2023-06-03

- (Jon) Updated the `json_rails_logger` gem to the latest 1.0.0 release.

## 1.6.1 - 2023-04-19

- (Jon) Complete re-write of the README information to ensure inclusion of
  latest changes and emphasis where required is met. Also now links to the
  appropriate additional tools needed to develop and test both the individual
  app and the HMLR suite locally.
- (Jon) Updated the `makefile` and `dockerfile` files to ensure the correct
  commands are used for development and release.
- (Jon) Refactors the elapsed time calculated for API requests to be resolved as
  microseconds rather than milliseconds. This is to improve the reporting of the
  elapsed time in the system tooling logs.
- (Jon) Minor text changes to the `Gemfile` to include instructions for running
  Epimorphics specific gems locally during the development of those gems.
- (Jon) Updated the production `json_rails_logger` gem version to be at least
  the current version `~>0.3.5` to cover out-of-sync release versions.
- (Jon) Updated the production `data_services_api` gem version to be at least
  the current version`~>1.3.3` to cover out-of-sync release versions.
- (Jon) Removed 'test' environment from sentry configuration to reduce
  unecessary monitoring charges
- (Jon) Updated the `sentry-rails` gem version to the current version`~>5.7`
  following warnings in the sentry dashboard about the out of date gem version
  being used.
- (Jon) Refactored better guards in `entrypoint.sh` to ensure the required env
  vars are set accordingly or deployment will fail noisily.
- (Jon) Refactored better guards in `configs/environment/production.rb` to
  ensure the required env vars are set accordingly or deployment will fail
  noisily.
- (Jon) Refactored the version cadence creation to include the PATCH property as
  per other Epimorphics apps.
- (Jon) Refactored the version cadence creation to include a SUFFIX value if
  provided; otherwise no SUFFIX is included in the version number.

## 1.6.0 - 2022-04-07

- (Ian) Adopt all of the current Epimorphics best-practice deployment patterns,
  including shared GitHub actions, updated Makefile and Dockerfile, Prometheus
  monitoring, and updated version of Sentry.
- (Ian) Updated the README as part of handover.

## 1.5.20 - 2023-04-17

- (Jon) Updated English & Welsh translations of the Changelog for current
  releases
- (Jon) Updated English & Welsh translations of the Landing page
- (Jon) Updated `version.rb` to include `SUFFIX` parameter for improved release
  cadence
- (Jon) Updated `package.json` to include current release cadence
- (Jon) Updated English Changelog for April 2023 Release
- (Jon) Updated English Changelog for Oct 2021 Release
- (Jon) Update Element-UI to latest 2.15.13 version
- (Jon) Updated .gitignore to handle dev files
- (Jon) updated to lock node to v14.21.3
- (Jon) Updated Land Boundaries to respective files
- (Jon) Update to include IE11 coverage for webpack

## 1.5.19.1 - 2021-12-09

- (Mairead) Update deployment workflow, dockerfile and assisting scripts
- (Joseph) Add link to privacy notice to footer
- (Joseph) Update gem dependencies
- (Joseph) Update yarn package dependencies

## 1.5.19 - 2021-06-28

- (Joseph) Add link to privacy notice to footer
- (Joseph) Update gem dependencies
- (Joseph) Update yarn package dependencies

## 1.5.18 - 2021-06-24

- (Joseph) Add localised text for Wales to the cookie banner

## 1.5.17 - 2021-05-04

- (Ian) Fix for GH-15: error 500 instead of HTTP 400 when user chooses a
  non-recognised location

## 1.5.16 - 2021-04-27

- (Ian) Updated correction to email address (GH-3)

## 1.5.15 - 2021-02-18

- (Ian) Some Welsh-language fixes suggested by Eleri

## 1.5.14 - 2021-01-20

- (Ian) Enable use of Welsh langauge affordances in all deployment environments

## 1.5.13 - 2021-01-12 (Ian)

- Updated regions for new Buckinghamshire UA creation
- update dependencies

## 1.5.12 - 2020-10-13 (Ian)

- fix link to broken page at linkeddata.org
- link to Welsh-language versions of some pages
- fix broken rendering of 'about UKHPI' page
- fix mutation of location names in non-JS view

## 1.5.11 - 2020-10-07 (Ian)

- Adjust the map UI to make the role of the layer selector (countries, counties
  LA's etc) clearer

## 1.5.10 - 2020-10-05 (Ian)

- Some additional Welsh language refinements, in particular date abbreviations

## 1.5.9 - 2020-10-02 (Ian)

- Additional fixes to the Welsh language localisation, including some
  corrections to Welsh mutations
- added Welsh version of accessibility statement

## 1.5.8 - 2020-09-29 (Ian)

- Update Rails and JS dependencies
- Various additional Welsh translation fixes, including support for consonant
  mutations (nb: this is a retrospective entry for the previous PR)

## 1.5.7 - 2020-09-24 (Ian)

- Fix problem `$t is not defined`, GH-263

## 1.5.6 - 2020-09-23 (Ian)

- Added accessibility statement

## 1.5.5 - 2020-09-22 (Ian)

- Fix WCAG colour contrast issue, and improve visual consistency by picking dark
  blue as the primary action colour

## 1.5.4 - 2020-09-22 (Ian)

- added skip-to-main-content link

## 1.5.3 - 2020-09-18 (Ian)

Updates to Welsh localization based on testing

- migrated some UKHPI documents (e.g changelog, about) into the UKHPI repo
- missing entries from message catalogue
- added a framework for consonant mutations and other grammar rule fixes

## 1.5.2 - 2020-09-17 (Ian)

A collection of fixes for various reported WCAG violations:

- fixed colour contrast in the footer
- added missing alt-text and aria roles on images and links
- ensure that all content is contained in landmarks
- ensure that all form elements have labels
- ensure that every page has an h1 element
- fix colour contrast issue in buttons by switching colour to GDS green
- fixed missing aria labels on buttons
- added focus-trapping and auto-focus for modal dialogues

## 1.5.1 - 2020-09-16 (Ian)

- Fix for GH-248: missing local authorities when using Welsh language mode. The
  change is to ensure that in the compiled `locations-data.js` and
  `locations_table.rb` files, we always have two labels (Welsh and English) for
  locations, even if it means re-using the English label. This is correct for
  Welsh LA's (e.g. Gwynedd), and a convenient approximation for English LA's
  that don't have an existing Welsh translation.

## 1.5.0 - 2020-09-14 (Ian)

- Added Welsh language mode for UKHPI

## 1.4.0 - 2020-08-13 (Ian)

- Beginning the process of moving to a Docker-based deployment pattern by adding
  an initial Dockerfile and adding some build support via a Makefile.

## 1.3.2 - 2020-07-6

- Update various gem dependencies to resolve CVE warnings
- Remove old warning about Bournemouth, Christchurch and Poole as client
  indicated it is no longer relevant

## 1.3.1

- Update `package.json` to constrain the version of `@babel/preset-env` to avoid
  build regression. GH-229

## 1.3.0

- Updated to latest version of locations and boundaries of local authorities

## 1.2.10

- Update `rack` gem in response to CVE-2019-16782

## 1.2.9

- Update the link to download all data in CSV (GH-215)

## 1.2.8 - 2019-12-17

- Do not error if the user requests MIME type JSON but sends an incorrectly
  encoded request

## 1.2.7 - 2019-12-10

- Ensure that a badly coded GSS code for the location results in a `BadArgument`
  error and hence an HTTP 400 response

## 1.2.6 - 2019-12-09

- Add `ActionController::BadRequest` to the list of exceptions that Sentry will
  ignore

## 1.2.5 - 2019-12-05

- Fix regression in use of unprotected `%` character in calls to `String.format`
  in Ruby 2.6

## 1.2.4 - 2019-10-10

- general update of gem versions
- fix deprecation warnings from MiniTest
- add release to Sentry configuration

## 1.2.3 2019-08-20

- Fix for GH-209: UKHPI not working on IE 11

## 1.2.2 2019-08-16

- Fix for GH-207: Sentry warning about circular data structures
- updated Sentr SDK to the new browser API

## 1.2.1 2019-08-15

- Fix for GH-206 to resolve over-large orange background on print button

## 1.2.0 2019-07-17

- Following build issues, the entire webpacker subsystem has been upgraded. This
  seems sufficient to warrant bumping the minor version number.
- Fix GH-205 to fix regression in data tables introduced by the build and
  dependency changes.

## 1.1.1 2019-07-17

- Update Rubygem and NPM dependencies to address CVEs

## 1.1.0 2019-06-03

Additions:

- GH-203 - show a warning when the user selects a location that does not yet
  have available statistics
