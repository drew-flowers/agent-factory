#!/usr/bin/env bash
# #517: skills/run-milestone/prices has a line with the date of the prices and one line for each model, with its price
# for a million tokens of each of four kinds.
source "$(dirname "$0")/../lib/factory.sh"
f="$ROOT/skills/run-milestone/prices"
[ -f "$f" ] || fail "no file $f"
dates="$(grep -cE '^date: [0-9]{4}-[0-9]{2}-[0-9]{2}$' "$f")"
[ "$dates" = 1 ] || fail "$dates lines with a date, expected 1"
models="$(grep -vE '^(date: .*|[[:space:]]*)$' "$f")"
[ -n "$models" ] || fail "no model line"
while IFS= read -r l; do
  grep -qE '^[^ =]+ input=[0-9]+(\.[0-9]+)? cache_write=[0-9]+(\.[0-9]+)? cache_read=[0-9]+(\.[0-9]+)? output=[0-9]+(\.[0-9]+)?$' <<<"$l" \
    || fail "a line that is neither the date nor a model's prices: $l"
done <<<"$models"
dup="$(cut -d' ' -f1 <<<"$models" | sort | uniq -d)"
[ -z "$dup" ] || fail "a model with more than one line: $dup"
exit 0
