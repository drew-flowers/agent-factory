#!/usr/bin/env bash
# #662: For every reason in the criterion's list, base-check.sh runs no check, says the reason on standard error and
# exits 2.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/326-lib.sh"
source "$(dirname "$0")/662-lib.sh"

usual_pr
fx_save repo

# refused <word in the reason> [args...]
refused() {
  local word="$1"; shift
  clear_records
  base_check "$@"
  expect_status 2
  LC_ALL=C grep -aqiF -- "$word" "$FX/stderr" || fail "standard error doesn't say: $word (arguments: $*)"
  [ -z "$(ran)" ] && [ ! -s "$REC/steps" ] || fail "a check ran (arguments: $*)"
}

# A missing argument.
refused usage
refused usage main
# An issue number that isn't a whole number above 0.
for n in "" 0 00 -5 +5 5.5 five ' 5' '5 ' $'5\n6' $'5\t' $'\xff'; do refused 'whole number' main "$n"; done
# A base that isn't on origin.
for base in nope '' 'ma*' $'\xff'; do refused 'on origin' "$base" 5; done
# An issue with no lock on origin, such as one whose number overflows.
refused 'no lock' main 7
refused 'no lock' main 99999999999999999999
# An origin that can't be read.
( g remote set-url origin "$FX/gone.git"; refused "can't read origin" main 5 ) || exit 1
# A PR that adds or changes no test file.
fx_restore repo
g switch -q --detach origin/main
echo code > "$WORK/code.txt"
fx_commit_here "Change code alone"
refused 'no test file' main 5
exit 0
