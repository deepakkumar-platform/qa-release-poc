#!/usr/bin/env bash
# usage: transition.sh KEY "Target status name"
source "$(dirname "$0")/lib.sh"
key="${1:?key}"; target="${2:?target status}"
id=$(jira GET "/rest/api/3/issue/$key/transitions" | jq -r --arg t "$target" '.transitions[] | select(.to.name==$t) | .id' | head -1)
[[ -n "$id" ]] || fail "No transition to \"$target\" available for $key"
jira POST "/rest/api/3/issue/$key/transitions" "{\"transition\":{\"id\":\"$id\"}}" >/dev/null
echo "$key moved to \"$target\""
