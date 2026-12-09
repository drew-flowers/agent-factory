#!/usr/bin/env bash
# #217: Given each result, then land.sh exits with a different code. Its first comment lines list each code and its
# result. "List": a line of the leading comment block that holds the code as a word and then the result's name, in
# capitals. Only MERGED exits 0.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/217-lib.sh"
land_repo
want=(MERGED REFUSED "CI FAILED" "CI STILL RUNNING" "NEEDS OWNER" BEHIND "NEEDS VERDICT")
# scenario <ci status> <gate status> <gate line>...: run land.sh with the fakes, and print its code and last line.
scenario() {
  local ci="$1" gate="$2"
  shift 2
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/217-lib.sh"
    land_repo
    play ci 1 "$ci" "CI failed: x (failure) https://example.com/1"
    [ "$ci" != 0 ] || play gate 1 "$gate" "$@"
    land 9
    echo "$STATUS $(tail -n 1 "$OUT")"
  )
}
declare -a got
got[0]="$(scenario 0 0 "GATE: MERGED into main")"
got[1]="$(scenario 3 0)"
got[2]="$(scenario 1 0)"
got[3]="$(scenario 2 0)"
got[4]="$(scenario 0 2 "GATE: NEEDS OWNER" "- x")"
got[5]="$(scenario 0 1 "GATE: NOT READY" "- branch is behind main: rebase it")"
got[6]="$(scenario 0 1 "GATE: NOT READY" "- no verdict for abc: run verify-pr")"
head="$(awk 'NR == 1 { next } /^#/ { print; next } { exit }' "$LAND_TOOLS/land.sh")"
seen=" "
for i in "${!want[@]}"; do
  code="${got[$i]%% *}"
  [ "${got[$i]#* }" = "LAND: ${want[$i]}" ] || fail "scenario $i: expected 'LAND: ${want[$i]}', got '${got[$i]#* }'"
  case "$seen" in *" $code "*) fail "the code $code is for two results" ;; esac
  seen="$seen$code "
  [ "$code" != 0 ] || [ "${want[$i]}" = MERGED ] || fail "the result ${want[$i]} exits 0"
  grep -qE "^#[[:space:]]+${code}[[:space:]]+${want[$i]}([[:space:]]|\$)" <<<"$head" \
    || fail "the leading comment lines don't list the code $code and ${want[$i]}"
done
exit 0
