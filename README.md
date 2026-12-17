# UK House Price Index (UKHPI) open data application

This is a web application that presents UK House Price Index open data, allowing
users to browse, compare, and download UKHPI statistics by geography, property
type, and time period. It is published on behalf of Land Registry (England and
Wales), Registers of Scotland, Land and Property Services (Northern Ireland) and
the UK Office for National Statistics (ONS).

Please see the other repositories in the [HM Land Registry Open
Data](https://github.com/epimorphics/hmlr-linked-data/) project for more
details.

Development work was carried out by [Epimorphics
Ltd](http://www.epimorphics.com), funded by [HM Land
Registry](https://www.gov.uk/government/organisations/land-registry).

Code in this repository is open-source under the MIT license. The UKHPI data
itself is freely available under the terms of the [Open Government
License](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/)

For more information about this project visit [the
wiki](https://github.com/epimorphics/ukhpi/wiki).

## Tech stack

| Layer | Technology |
|---|---|
| Backend | Ruby on Rails 8, served via Puma |
| Frontend | Vue 2 SPA, bundled via Vite Rails |
| Data | SPARQL endpoint queried via the `data_services_api` gem |
| Maps | Leaflet |
| Charts | D3 (v1–v3 modules) |
| UI components | Element UI |
| Internationalisation | Vue I18n (English / Welsh) |
| Error tracking | Sentry |
| Logging | Structured JSON via the `epilog_rails` gem |
| CSS | Sass + PostCSS + GOV.UK Frontend |

The Rails layer handles routing and data fetching; the Vue layer owns the UI,
state (Vuex), and client-side routing (Vue Router).

## Developer setup

### 1. Install Ruby

Use [rbenv](https://github.com/rbenv/rbenv) or [asdf](https://asdf-vm.com) to
install the version pinned in `.ruby-version` (currently `3.4.9`).

With rbenv:

```bash
rbenv install        # reads .ruby-version automatically
gem install bundler
```

### 2. Install Node

Use [nvm](https://github.com/nvm-sh/nvm) to install the version pinned in
`.nvmrc` (currently `26`):

```bash
nvm install          # reads .nvmrc automatically
nvm use
```

### 3. Enable Yarn

Yarn 4 is managed via Corepack. Node 25 and later no longer bundle Corepack,
so install it from npm first:

```bash
npm install -g corepack
corepack enable
corepack prepare     # installs the exact version declared in package.json
```

### 4. Authenticate with the private gem registry

The `data_services_api` and `epilog_rails` gems are hosted on the
Epimorphics GitHub Package Registry. You need a GitHub Personal Access Token
with the `read:packages` scope.

Configure Bundler with your token:

```bash
./bin/bundle config set --local rubygems.pkg.github.com epimorphics:<your-token>
```

### 5. Install dependencies

```bash
./bin/bundle install   # Ruby gems
yarn install           # Node modules
```

### 6. Environment variables

`.env.development` contains sensible defaults for local development and is
checked in — no copying required. The app will start without any further
configuration.

If you need to override a value (e.g. point at a different API), create
`.env.local` alongside it. Both are loaded by dotenv, and `.env.local` takes
precedence. `.env.local` is gitignored, so secrets belong there.

| Variable | Default | Purpose |
|---|---|---|
| `API_SERVICE_URL` | `http://localhost:8888` | Backing SPARQL/data API |
| `PORT` | `3002` | Rails server port |
| `METRICS_PORT` | `9395` | Port for Puma's Prometheus metrics server, bound in development only |
| `RAILS_ENV` | `development` | Rails environment. Also read by Vite, which reports it in the browser bundle |
| `LOG_LEVEL` | `debug` | Log verbosity |
| `SENTRY_DSN` | — | The server reports errors to Sentry only when this is set; leave it unset locally and in CI. See the wiki's [Sentry](https://github.com/epimorphics/internal/wiki/Sentry) page |
| `SENTRY_ENVIRONMENT` | `development` | Required with a DSN: `production`, `staging` or `development`. The app won't start with any other value. The browser bundle also reads it at build time |
| `SENTRY_DEPLOYMENT` | — | Required with a DSN: the deployment's own name (`prod`, `preprod`, `dev`), sent to Sentry as the `deployment` tag |
| `SENTRY_LOG_LEVEL` | `warn` | Verbosity of the Sentry SDK's own diagnostics, independent of `LOG_LEVEL`. Raise to `debug` to see why an event was or was not sent |
| `SENTRY_ENABLED`, `SENTRY_BAND`, `SENTRY_HOSTNAME`, `SENTRY_API_KEY` | — | Browser bundle only, read at build time; the server no longer reads them. Moving the browser to the standard is a separate change |
| `SENTRY_ORG` | `epimorphics-ltd` | Sentry organisation, used at build time for source map upload |
| `SENTRY_PROJECT` | `lr-dgu-ukhpi` | Sentry project, used at build time for source map upload and the browser's release name |
| `SENTRY_AUTH_TOKEN` | — | Required only for production builds (source map upload) |
| `VITE_RUBY_BASE` | `/` | URL prefix baked into built asset paths. Read by Vite when assets are built, not by Rails at runtime |

Deployments that set the older `SENTRY_API_KEY` (the DSN) and the deployment's name in
`SENTRY_ENVIRONMENT` keep working unchanged: `entrypoint.sh` translates them to the
server variables above before Rails starts.

Vite exposes any variable prefixed with `VITE_`, `RAILS_`, `HMLR_`, `LOG_`,
or `SENTRY_` to the browser bundle.

## Data API

The app queries a backing data API at `API_SERVICE_URL` (default
`http://localhost:8888`). To run it locally, install Maven and follow the
instructions in the
[lr-data-api](https://github.com/epimorphics/lr-data-api) repository, ensuring
it listens on port `8888`.

### API logging and metrics

`ApiRequestLogSubscriber` logs every API request, response, retry and failure,
and `ApiPrometheusSubscriber` records the matching metrics. Both listen to the
`*.data_services_api` notifications that the gem emits, so service objects must
not log API calls themselves: doing so produces duplicate entries that drift out
of step with the gem's behaviour.

API log entries describe the call to the API in `upstream_*` fields
(`upstream_url`, `upstream_method`, `upstream_path`, `upstream_status`,
`upstream_time`), so `status`, `path` and `request_time` always describe the
incoming request. API failures are logged at WARN: when the request fails as a
result, its completed entry is the one ERROR. To follow one request through
ukhpi and the data API, search Kibana for its `log_request_id`.

`config/initializers/subscribers.rb` references each subscriber class on boot,
and is load-bearing. `attach_to` only runs when the class is first loaded,
nothing else references these classes by name, and eager loading is off in
development and test. Without the initializer the subscribers silently never
attach outside production, so API logging and metrics do nothing locally with no
error to notice.

## Running locally

```bash
bin/dev
```

This starts the Rails server and Vite dev server together. The app is served on
port 3002 by default, using the defaults in `.env.development`.

To override environment variables, pass your env file(s) explicitly:

```bash
bin/dev -e .env.local,.env.development
```

`.env.local` is gitignored — put local overrides there. Files listed later take
lower precedence, so `.env.development` acts as the fallback.

To use the debugger, start foreman without the web process and run Rails
separately:

```bash
foreman start -f Procfile.dev -e .env.development web=0,all=1
./bin/rails server -p 3002 -b 0.0.0.0
```

## Testing

```bash
./bin/spring stop      # avoid stale Spring state
./bin/rails test
```

Tests use VCR cassettes under `test/vcr_cassettes/`. To discard cassettes and
force live HTTP calls on the next run:

```bash
rm test/vcr_cassettes/*
```

To rebuild Vite assets before running tests:

```bash
./bin/vite build --clobber --mode=test
./bin/rails test
```

View the coverage report after a test run:

```bash
open coverage/index.html
```

### End-to-end tests (Playwright)

One-time browser install:

```bash
yarn playwright install --with-deps chromium
```

Run the suite (the Rails server must be running, or Playwright will start it automatically):

```bash
yarn test:e2e
```

Open the interactive UI runner:

```bash
yarn test:e2e:ui
```

View the last HTML report:

```bash
yarn test:e2e:report
```

Test files live in `test/playwright/`. Results and reports are written to
`tmp/test-results/` and `tmp/playwright-report/` respectively (both gitignored).

#### Running against a deployed environment

Set `E2E_BASE_URL` to any URL from [Environments](#environments). For
pre-production, also pass the Basic Auth [credentials](#credentials):

```bash
E2E_BASE_URL=https://hmlr-preprod-pres.epimorphics.net/app/ukhpi/ \
E2E_USERNAME=user \
E2E_PASSWORD=secret \
yarn test:e2e
```

#### In CI

The **E2E Tests** workflow (`.github/workflows/e2e.yml`) is manual only: run it
from **Actions > E2E Tests > Run workflow**. It always targets pre-production.
The dev hosts are too small to complete some of the large queries the suite
makes, so runs against dev fail for reasons unrelated to the code.

## Linting

```bash
./bin/bundle exec rubocop -a          # Ruby — auto-corrects safe offences
yarn lint:fix                         # JS / TS / Vue — ESLint with auto-fix
./bin/bundle exec haml-lint app/      # HAML templates
```

## Generating location files

The location files are generated from the UKHPI data using the
`lib/tasks/location.rake` script. This script reads the UKHPI data from the
`SERVER` env var and generates the following updated location files:

- `app/models/locations_table.rb`
- `app/javascript/data/locations_data.js`

To generate the location files, run the following command:

```bash
SERVER=https://landregistry.data.gov.uk/app/ukhpi ./bin/rails ukhpi:locations
```

**Note:** The `SERVER` env var should point to the appropriate SPARQL endpoint.
Please verify the endpoint before running the command.

Further details on the generation of location files can be found in the
[wiki](https://github.com/epimorphics/ukhpi/wiki/Updating-geographies).

## Building and publishing

> [!WARNING]
> Do not trigger deployments concurrently. ukhpi, ppd-explorer,
> standard-reports-ui and lr-landing all deploy to the same hosts with the
> same Ansible playbook, and nothing stops two deploys from overlapping. Before
> pushing to `dev`, `preprod` or `prod`, check the Actions tab of all four
> repositories and wait for any deploy in progress to finish.

The `Makefile` is scoped to the Docker image build and publish pipeline.

```bash
make image     # Build the Docker image (requires .github-token)
make publish   # Tag and push to AWS ECR
make vars      # Print all build variables
make tag       # Print the computed image tag
make version   # Print the application version
```

Variables can be overridden on the command line, e.g.:

```bash
STAGE=preprod make publish
```

Branch-to-environment mapping is defined in `deployment.yaml`. CI runs
`publish` and `deploy` automatically on push via
`.github/workflows/publish-deploy.yml`.

## Releases

Releases follow the [Frontend Release Process](https://github.com/epimorphics/internal/wiki/Release-Process-Frontend).

The canonical version file is `app/lib/version.rb`. The changelog is maintained in `CHANGELOG.md`.

Environment branches are kept as strict fast-forward pointers to tagged commits on `dev`. URLs for each environment are listed under [Environments](#environments).

After promoting to pre-production, run the E2E workflow (see
[In CI](#in-ci)) to verify it.

## Environments

| Branch | Environment | URL | Basic Auth |
|--------|-------------|-----|------------|
| `dev` | Dev | https://hmlr-dev-pres.epimorphics.net/app/ukhpi/ | No |
| `preprod` | Pre-production | https://hmlr-preprod-pres.epimorphics.net/app/ukhpi/ | Yes |
| `prod` | Production | https://landregistry.data.gov.uk/app/ukhpi/ | No |

Pushing to an environment branch builds, publishes and deploys to that
environment (see [Building and publishing](#building-and-publishing)).

### Credentials

Pre-production is protected by HTTP Basic Auth. The credentials are not stored
in this repository: ask Ops for them. The E2E workflow reads the same
credentials from the `E2E_USERNAME` and `E2E_PASSWORD` repository secrets.

## Observability

Metrics for the presentation hosts of all HMLR apps are in
[Grafana](https://grafana-hmlr.epimorphics.net/). Use it to see how each
environment has behaved over time and to line up a problem with when it
started. Ask Ops for access.

## Upgrading Rails

Bumping the `rails` gem is only half of an upgrade. Each time, also:

1. Run `./bin/rails app:update` and review what it proposes file by file. It
   offers to overwrite most of `bin/` and `config/` with the stock templates:
   keep the genuinely new settings and reject anything that replaces
   app-specific configuration (answer `d` at the prompt to see the diff).
2. Use the `config/initializers/new_framework_defaults_X_Y.rb` it generates to
   turn the new framework defaults on a few at a time, running the tests and
   comparing response headers (`curl -I`) as you go.
3. Once they are all on, move `config.load_defaults` in `config/application.rb`
   forward to the new version and delete that initializer.

Without the last step the app keeps running on the previous version's
defaults. That is how it came to be on Rails 8.1 with the defaults of Rails 4
([#658](https://github.com/epimorphics/ukhpi/issues/658)).

## Dependency maintenance

```bash
./bin/bundle outdated --only-explicit   # Check for outdated gems
yarn upgrade-interactive                # Interactive Node module upgrades
```
