#!/usr/bin/env bash
# Hybrid gate. Critical must be 100% else RED. Standard: >=90 GREEN, 70-89 AMBER, <70 RED.
# usage: grade.sh results.json  -> writes grade.json next to it, prints GRADE=.. lines (for $GITHUB_OUTPUT)
f="${1:?results.json}"; dir=$(dirname "$f")
read -r ct cp st sp < <(jq -r '[ (map(select(.tier=="critical"))|length), (map(select(.tier=="critical" and .pass))|length), (map(select(.tier=="standard"))|length), (map(select(.tier=="standard" and .pass))|length) ] | @tsv' "$f")
pct=$(( st == 0 ? 100 : sp * 100 / st ))
if   [[ "$cp" -ne "$ct" ]]; then grade=RED;   why="Critical tests failed ($cp/$ct) - 100% required"
elif [[ "$pct" -ge 90 ]];  then grade=GREEN; why="All critical passed; standard $pct% (>=90)"
elif [[ "$pct" -ge 70 ]];  then grade=AMBER; why="All critical passed; standard $pct% (70-89) - QA lead decision needed"
else                            grade=RED;   why="Standard pass rate $pct% (<70)"; fi
failed=$(jq -r '[.[]|select(.pass|not)|"- ["+.tier+"] "+.name+" ("+.reason+")"]|join("\n")' "$f")
jq -n --arg grade "$grade" --arg why "$why" --arg failed "$failed" --argjson ct "$ct" --argjson cp "$cp" --argjson st "$st" --argjson sp "$sp" --argjson pct "$pct" \
  '{grade:$grade,reason:$why,critical:{total:$ct,passed:$cp},standard:{total:$st,passed:$sp,percent:$pct},failed:$failed}' > "$dir/grade.json"
echo "GRADE=$grade"; echo "REASON=$why"
