#!/usr/bin/env bash
# #323: Given a bash3.2 on PATH, and a test file that holds $(case $n in 4) echo four ;; esac). When the check runs,
# then it fails, and its output names that file and bash 3.2. Bash 5 parses that line, so only bash 3.2 can fail it.
# Each case also has scripts that bash 3.2 parses, and the output names none of them with bash 3.2. The same for a
# test file whose name has a space, and for a script that isn't a test.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/323-lib.sh"
for bad in test/t.test.sh "test/a b.test.sh" test/sub/deep.test.sh bin/x.sh; do
  rm -rf "${CO:?}/test" "${CO:?}/bin"
  fx_good_scripts
  fx_script "$bad" 'echo before' "$BAD32" 'echo "$x"'
  bash -n "$CO/$bad" || fail "bash 5 doesn't parse $bad"
  run_check with32
  [ "$STATUS" != 0 ] || fail "with $bad that bash 3.2 can't parse, the check passed"
  [ -n "$(lines_naming "$bad")" ] || fail "with $bad that bash 3.2 can't parse, no output line names $bad and bash 3.2"
  for good in test/good.test.sh "test/with space.test.sh" bin/tool.sh; do
    [ -z "$(lines_naming "$good")" ] || fail "with $bad, an output line names $good, which bash 3.2 parses: $(lines_naming "$good")"
  done
done
exit 0
