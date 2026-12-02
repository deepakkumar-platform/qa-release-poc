#!/usr/bin/env bash
# Gate 2: ticket has a Fix Version AND that release is approved.
# "Approved" = version description contains the marker [APPROVED] (override with RELEASE_APPROVED_MARKER).
# usage: check-release.sh KEY
source "$(dirname "$0")/lib.sh"
key="${1:?ticket key}"; marker="${RELEASE_APPROVED_MARKER:-[APPROVED]}"
issue=$(jira GET "/rest/api/3/issue/$key?fields=fixVersions")
count=$(jq '.fields.fixVersions | length' <<<"$issue")
[[ "$count" -gt 0 ]] || fail "Jira release gate FAILED: $key has no Fix Version"
ok=0
while read -r id; do
  v=$(jira GET "/rest/api/3/version/$id")
  name=$(jq -r .name <<<"$v"); desc=$(jq -r '.description // ""' <<<"$v")
  if [[ "$desc" == *"$marker"* ]]; then echo "Release \"$name\" is approved"; ok=1
  else echo "Release \"$name\" is NOT approved (description lacks $marker)"; fi
done < <(jq -r '.fields.fixVersions[].id' <<<"$issue")
[[ "$ok" -eq 1 ]] || fail "Jira release gate FAILED: no approved release on $key"
echo "Jira release gate passed"
