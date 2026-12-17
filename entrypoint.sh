#!/bin/bash
set -e

export WORKDIR=${WORKDIR:-'/rails'}
cd ${WORKDIR}
# Remove any pre-existing server.pid for Rails.
rm -f ./tmp/pids/server.pid
mkdir -pm 1777 ./tmp

# Set the environment
[ -z "$RAILS_ENV" ] && RAILS_ENV=production

# Accept the Sentry variables that deployments set before the standard: the DSN
# in SENTRY_API_KEY, and the deployment's own name in SENTRY_ENVIRONMENT. It does
# nothing for a deployment that sets SENTRY_DEPLOYMENT.
# See https://github.com/epimorphics/internal/wiki/Sentry
if [ -z "${SENTRY_DEPLOYMENT:-}" ]; then
  : "${SENTRY_DSN:=${SENTRY_API_KEY:-}}"
  SENTRY_DEPLOYMENT="${SENTRY_ENVIRONMENT:-}"
  case "$SENTRY_DEPLOYMENT" in
    dev | development) SENTRY_ENVIRONMENT=development ;;
    preprod | uat | staging) SENTRY_ENVIRONMENT=staging ;;
    prod | production) SENTRY_ENVIRONMENT=production ;;
  esac
  export SENTRY_DSN SENTRY_ENVIRONMENT SENTRY_DEPLOYMENT
fi

# Check for API Service URL env var
if [ -z "$API_SERVICE_URL" ]
then
  echo "{\"ts\":\"$(date -u +%FT%T.%3NZ)\",\"level\":\"ERROR\",\"message\":\"API_SERVICE_URL not set\"}" >&2
  exit 1
else
  echo "{\"ts\":\"$(date -u +%FT%T.%3NZ)\",\"level\":\"INFO\",\"message\":\"API_SERVICE_URL=${API_SERVICE_URL}\"}"
fi

# Handle secrets based on env
[ "$RAILS_ENV" == "production" ] && [ -z "$SECRET_KEY_BASE" ] && SECRET_KEY_BASE=$(./bin/rails secret) && export SECRET_KEY_BASE

[ -n "$RAILS_RELATIVE_URL_ROOT" ] && echo "{\"ts\":\"$(date -u +%FT%T.%3NZ)\",\"level\":\"INFO\",\"message\":\"RAILS_RELATIVE_URL_ROOT=${RAILS_RELATIVE_URL_ROOT}\"}"

echo "{\"ts\":\"$(date -u +%FT%T.%3NZ)\",\"level\":\"INFO\",\"message\":\"exec ./bin/rails server -e ${RAILS_ENV} -b 0.0.0.0\"}"

exec ./bin/rails server -e "${RAILS_ENV}" -b 0.0.0.0
