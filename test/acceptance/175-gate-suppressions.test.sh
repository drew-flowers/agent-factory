#!/usr/bin/env bash
# #175, #178: Given SUPPRESSIONS='shellcheck disable' on the trunk, AUTO_MERGE=on, and a passing risk:low PR into the
# trunk that adds the line "# shellcheck disable=SC2086" to a.sh, when the gate runs, then it doesn't merge, and its
# one reason names the suppression and a.sh. The same when the line is added in the middle of an a.sh that the
# trunk already has, with CRLF line endings.
# Into a milestone branch, the gate merges the same PR and flags the same reason, which names the suppression and
# a.sh, in its output and in the factory-flags: comment.
# Only added lines count: a PR that removes such a line from the trunk's a.sh, or removes a.sh, gets no reason about
# a suppression, into the trunk or, for the line, into a milestone branch, where the gate would flag it.
# An empty SUPPRESSIONS turns the rule off: SUPPRESSIONS=, SUPPRESSIONS='' and SUPPRESSIONS="". So does no
# SUPPRESSIONS line, also when the caller's shell sets SUPPRESSIONS, since the gate reads its settings from the
# trunk. Each of these PRs adds the line, and the gate would merge it.
# #178: an added line that holds a byte that isn't valid UTF-8 still counts, with the gate in a UTF-8 locale. And
# SUPPRESSIONS matches the text of each added line as it is in the file, so a regex anchored with ^ and $ works as
# on the line itself, with an LF line ending and with a CRLF one: a CR at the end of a line doesn't count.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/175-lib.sh"
source "$(dirname "$0")/30-lib.sh"

# sup_main <name> [value]: name a commit of main, from start, that sets SUPPRESSIONS=<value>, exactly as given, as
# fx_suppressions does. With no value, it has no SUPPRESSIONS line. Then the PR's lock and implementation on it.
sup_main() {
  local name="$1"; shift
  gc_at start
  gc_drop '^SUPPRESSIONS='
  [ $# -eq 0 ] || printf 'SUPPRESSIONS=%s\n' "$1" >> "$WORK/.factory/config"
  gc_name "$name"
}

gc_repo on
sup_main sup "'shellcheck disable'"; gc_lock sup
gc_file a.sh "$SUP_LINE"; gc_name sup-add
gc_at sup; printf 'echo one\r\necho two\r\n' > "$WORK/a.sh"; gc_name sup-crlf; gc_lock sup-crlf
gc_file a.sh "$(printf 'echo one\r\n%s\r\necho two\r' "$SUP_LINE")"; gc_name sup-crlf-add
gc_at sup; printf 'echo one\n%s\necho two\n' "$SUP_LINE" > "$WORK/a.sh"; gc_name sup-a; gc_lock sup-a
printf 'echo one\necho two\n' > "$WORK/a.sh"; gc_name sup-a-line
gc_at sup-a-impl; g rm -q a.sh; gc_name sup-a-file
gc_at sup-impl; gc_file a.sh "$SUP_LINE $(printf '\377')"; gc_name sup-not-utf8
for off in bare:"" single:"''" double:'""' unset; do
  if [ "$off" = unset ]; then sup_main unset; else sup_main "${off%%:*}" "${off#*:}"; fi
  gc_lock "${off%%:*}"; gc_file a.sh "$SUP_LINE"; gc_name "${off%%:*}-add"
done
sup_main anchored "'^$SUP_LINE\$'"; gc_lock anchored
gc_file a.sh "$SUP_LINE"; gc_name anchored-lf
gc_at anchored-impl; gc_file a.sh "$SUP_LINE"$'\r'; gc_name anchored-crlf
gc_save

# trunk_case <main> <head>: a PR into the trunk that adds the suppression gets one reason, which names it.
trunk_case() {
  gc_pr "$1" "$1-lock" "$2"
  fx_gate 9
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  state_is '.pulls["9"].merged == false'
  expect_suppression_reason "$OUT"
}
trunk_case sup sup-add
[ "$(grep -cE '^- ' "$OUT")" = 1 ] || fail "expected one reason"
trunk_case sup-crlf sup-crlf-add

gc_pr sup sup-lock sup-add milestone-2
fx_gate 9
expect_status 0
expect_line "GATE: MERGED into milestone-2"
state_is '.pulls["9"].merged == true'
state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" > "$FX/flags"
expect_suppression_reason "$FX/flags"
fx_comments 9 | grep '^"factory-flags:' | grep -i suppression | grep -qF a.sh \
  || fail "the factory-flags: comment doesn't name the suppression and a.sh"

for head in sup-a-line sup-a-file; do
  gc_pr sup-a sup-a-lock "$head"
  fx_gate 9 --dry-run
  expect_status 0
  expect_no_suppression
  expect_line "GATE: WOULD MERGE into main"
done
gc_pr sup-a sup-a-lock sup-a-line milestone-2
fx_gate 9
expect_status 0
expect_no_suppression
expect_line "GATE: MERGED into milestone-2"
state_is '.issues["5"].labels | map(.name) | index("factory:flagged") == null'

# off_case <main> [caller]: the gate would merge the PR that adds the suppression, with no reason about it. With
# "caller", the caller's shell sets SUPPRESSIONS='shellcheck disable'.
off_case() {
  gc_pr "$1" "$1-lock" "$1-add"
  if [ $# -gt 1 ]; then SUPPRESSIONS='shellcheck disable' fx_gate 9 --dry-run; else fx_gate 9 --dry-run; fi
  expect_status 0
  expect_line "GATE: WOULD MERGE into main"
  expect_no_suppression
}
off_case bare
off_case single
off_case double
off_case unset
off_case unset caller

( loc="$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -n 1)"
  [ -n "$loc" ] || fail "no UTF-8 locale on this machine: locale -a lists none of C.UTF-8 or en_US.UTF-8"
  # The test's own greps read the gate's output byte by byte.
  export LC_ALL=C
  gc_pr sup sup-lock sup-not-utf8
  LC_ALL="$loc" fx_gate 9 --dry-run
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  expect_suppression_reason "$OUT"
) || exit 1

for ending in lf crlf; do
  gc_pr anchored anchored-lock "anchored-$ending"
  fx_gate 9 --dry-run
  expect_status 2
  expect_line "GATE: NEEDS OWNER"
  expect_suppression_reason "$OUT"
done
exit 0
