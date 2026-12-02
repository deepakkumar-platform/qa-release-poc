#!/usr/bin/env bash
# Runs tests.tsv against BASE_URL, writes results.json and a markdown summary.
# SANITY_FORCE_FAIL="name1;name2" forces named tests to fail (demo of amber/red).
# usage: run.sh BASE_URL [OUT_DIR]
BASE="${1:?base url}"; OUT="${2:-sanity-out}"; mkdir -p "$OUT"
FORCE="${SANITY_FORCE_FAIL:-}"
res="$OUT/results.ndjson"; : > "$res"
while IFS=$'\t' read -r tier name method path body expect jqa; do
  [[ -z "$tier" || "$tier" == \#* ]] && continue
  args=(-s -o "$OUT/body.tmp" -w '%{http_code}' -X "$method")
  [[ "$body" != "-" ]] && args+=(-H 'Content-Type: application/json' --data "$body")
  code=$(curl "${args[@]}" "$BASE$path" || echo 000)
  pass=true; why=""
  [[ "$code" == "$expect" ]] || { pass=false; why="expected HTTP $expect, got $code"; }
  if $pass && [[ "$jqa" != "-" ]]; then
    [[ "$(jq -r "$jqa" "$OUT/body.tmp" 2>/dev/null)" == "true" ]] || { pass=false; why="assertion failed: $jqa"; }
  fi
  if [[ -n "$FORCE" && ";$FORCE;" == *";$name;"* ]]; then pass=false; why="forced failure (demo)"; fi
  jq -nc --arg tier "$tier" --arg name "$name" --argjson pass "$pass" --arg why "$why" '{tier:$tier,name:$name,pass:$pass,reason:$why}' >> "$res"
  printf '%-9s %-4s %s %s\n' "$tier" "$($pass && echo PASS || echo FAIL)" "$name" "$why"
done < "$(dirname "$0")/tests.tsv"
rm -f "$OUT/body.tmp"
jq -s . "$res" > "$OUT/results.json"
