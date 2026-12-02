#!/usr/bin/env bash
# Shared helpers. Config comes ONLY from environment (GitHub secrets/variables):
#   JIRA_BASE_URL  e.g. https://yourteam.atlassian.net
#   JIRA_USER_EMAIL, JIRA_API_TOKEN  (Basic auth)
set -euo pipefail
: "${JIRA_BASE_URL:?JIRA_BASE_URL not set}" "${JIRA_USER_EMAIL:?JIRA_USER_EMAIL not set}" "${JIRA_API_TOKEN:?JIRA_API_TOKEN not set}"
JIRA_BASE_URL="${JIRA_BASE_URL%/}"

jira() { # jira METHOD PATH [json-body]
  local method="$1" path="$2" body="${3:-}"
  local args=(-sS -u "$JIRA_USER_EMAIL:$JIRA_API_TOKEN" -H 'Accept: application/json' -X "$method" -w '\n%{http_code}')
  [[ -n "$body" ]] && args+=(-H 'Content-Type: application/json' --data "$body")
  local out code
  out=$(curl "${args[@]}" "$JIRA_BASE_URL$path")
  code="${out##*$'\n'}"; out="${out%$'\n'*}"
  if [[ "$code" -ge 400 ]]; then echo "Jira API $method $path -> HTTP $code: $out" >&2; return 1; fi
  printf '%s' "$out"
}

# First Jira key (ABC-123) found in the given strings
extract_key() { printf '%s\n' "$@" | grep -oE '[A-Z][A-Z0-9]+-[0-9]+' | head -1; }

notice() { echo "::notice::$*"; }
fail()   { echo "::error::$*"; exit 1; }
