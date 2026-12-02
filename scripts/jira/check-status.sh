#!/usr/bin/env bash
# Gate 1: ticket must be in the expected status (default "Ready for QA").
# usage: check-status.sh KEY [EXPECTED_STATUS]
source "$(dirname "$0")/lib.sh"
key="${1:?ticket key}"; expected="${2:-Ready for QA}"
issue=$(jira GET "/rest/api/3/issue/$key?fields=status,summary")
status=$(jq -r '.fields.status.name' <<<"$issue")
echo "Ticket $key: \"$(jq -r '.fields.summary' <<<"$issue")\" is in status \"$status\""
[[ "$status" == "$expected" ]] || fail "Jira status gate FAILED: $key is \"$status\", expected \"$expected\""
echo "Jira status gate passed"
