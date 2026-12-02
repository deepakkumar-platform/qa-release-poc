#!/usr/bin/env bash
# usage: comment.sh KEY "text (multi-line ok)"   -> posts an ADF comment, one paragraph per line
source "$(dirname "$0")/lib.sh"
key="${1:?key}"; text="${2:?text}"
body=$(jq -Rn --arg t "$text" '{body:{type:"doc",version:1,content:([$t|split("\n")[]|select(length>0)|{type:"paragraph",content:[{type:"text",text:.}]}])}}')
jira POST "/rest/api/3/issue/$key/comment" "$body" >/dev/null
echo "Comment added to $key"
