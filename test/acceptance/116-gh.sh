#!/usr/bin/env bash
# For the #116 tests: a gh in front of the fake gh (test/lib/bin/gh). See 116-lib.sh.
# GET .../actions/workflows: answered from $FX116/workflows.json if it exists, as GitHub answers, a page at a time,
# with --jq applied as gh applies it. Otherwise the fake gh answers.
# GET .../commits/<sha>/check-runs: a poll. Each one adds a line to $FX116/polls. Before the k-th poll is answered,
# if $FX116/runs.<k> exists, it becomes the check runs on <sha>.
fx="${FX116:?}"
jq_expr=""; path=""; prev=""
for a in "$@"; do
  case "$prev" in --jq | -q) jq_expr="$a" ;; esac
  case "$a" in --jq=*) jq_expr="${a#--jq=}" ;; *actions/workflows* | *check-runs*) path="$a" ;; esac
  prev="$a"
done
case "$path" in
  *actions/workflows*)
    if [ -f "$fx/workflows.json" ]; then
      page=1
      if [[ "$path" =~ [?\&]page=([0-9]+) ]]; then page="${BASH_REMATCH[1]}"; fi
      body="$(jq -c --argjson p "$page" '{total_count: length, workflows: (if $p == 1 then . else [] end)}' \
        "$fx/workflows.json")" || exit 1
      if [ -n "$jq_expr" ]; then jq -rc "$jq_expr" <<<"$body"; else printf '%s\n' "$body"; fi
      exit $?
    fi
    ;;
  *check-runs*)
    echo poll >> "$fx/polls"
    n="$(wc -l < "$fx/polls" | tr -d ' ')"
    if [ -f "$fx/runs.$n" ] && [[ "$path" =~ commits/([^/?]+)/check-runs ]]; then
      jq --arg sha "${BASH_REMATCH[1]}" --slurpfile r "$fx/runs.$n" '.check_runs[$sha] = $r[0]' "$FAKE_GH_STATE" \
        > "$FAKE_GH_STATE.116" && mv "$FAKE_GH_STATE.116" "$FAKE_GH_STATE"
    fi
    ;;
esac
exec "$(dirname "${BASH_SOURCE[0]}")/../lib/bin/gh" "$@"
