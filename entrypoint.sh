#!/usr/bin/env bash
set -Eeuo pipefail

SENTRY_SCRIPT="/app/node_modules/@plone-collective/volto-sentry/scripts/create-sentry-release.sh"

if [[ ("${1:-}" == "node" || "${1:-}" == */node) && "${*: -1}" == *"build/server.js" ]]; then
  if [[ -x "$SENTRY_SCRIPT" && -n "${SENTRY_AUTH_TOKEN:-}" && -n "${SENTRY_URL:-}" && -n "${SENTRY_ORG:-}" && -n "${SENTRY_PROJECT:-}" && -n "${SENTRY_RELEASE:-}" ]]; then
    (cd /app && "$SENTRY_SCRIPT") &
  fi
  echo "Starting Volto"
fi

exec "$@"
