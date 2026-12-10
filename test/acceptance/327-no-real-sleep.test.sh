#!/usr/bin/env bash
# #327: this repo's ban on a real sleep in a test. A throwaway checkout holds this repo's check, .factory/bans and
# bans.sh. Then:
# - a file under test/ that sleeps 3 seconds for real, as the word sleep and the number 3: the check fails, and its
#   output names the file, the line and the fix. The same for the other real sleeps of a second or more: 1, 05,
#   1.5, 2m, infinity, a quoted '3', /bin/sleep, after &&, and in a loop.
# - files under test/ that hold only sleep 0, sleep 0.1 in a poll, sleep "$POLL", sleep .5, or a function named
#   sleep (both forms, and exported): the ban doesn't fire for them.
# - scripts outside test/ that sleep 3 seconds for real: the ban doesn't fire for them.
# One run of the check covers every case. The checkout has no *.test.sh files, so the check runs no tests in it.
source "$(dirname "$0")/../lib/factory.sh"

# The banned word, built in two parts, so that the ban doesn't match this file.
S=sl; S="${S}eep"
CO="$FX/checkout"

git init -q "$CO" || fail "git init"
mkdir -p "$CO/.factory/rules" "$CO/skills/ste/tools" || fail "mkdir"
cp "$ROOT/.factory/check.sh" "$ROOT/.factory/bans" "$CO/.factory/" || fail "copy the check and the bans"
cp "$ROOT/.factory/rules/bans.sh" "$CO/.factory/rules/" || fail "copy bans.sh"
cp "$ROOT/skills/ste/tools/"* "$CO/skills/ste/tools/" || fail "copy the ste linter"

# script <path> <line>...: a tracked bash script with each <line>, then a last line, echo finished.
script() {
  local path="$1"
  shift
  mkdir -p "$CO/$(dirname "$path")"
  printf '%s\n' '#!/usr/bin/env bash' "$@" 'echo finished' > "$CO/$path"
  git -C "$CO" add -- "$path" >/dev/null 2>&1 || fail "git add $path"
}

# run_check: run the check on the checkout. Sets STATUS, with the output in $OUT.
run_check() {
  git -C "$CO" commit -q -m "Change" >/dev/null 2>&1
  STATUS=0
  (unset FACTORY_CHECK_TESTS FACTORY_CHECK_SHARD FACTORY_RESULTS; bash "$CO/.factory/check.sh" "$CO") > "$OUT" 2>&1 \
    || STATUS=$?
}

# The allowed forms, under test/.
script test/lib/zero.sh "$S 0"
script test/lib/poll.sh 'i=0' 'while [ ! -e "$HOME/ready" ] && [ "$i" -lt 50 ]; do' "  $S 0.1; i=\$((i + 1))" 'done'
script test/lib/var.sh 'POLL="${POLL:-0.1}"' "$S \"\$POLL\""
script test/lib/half.sh "$S .5"
script test/lib/fake-a.sh "$S() { echo \"\$1\" >> \"\$HOME/slept\"; }" "export -f $S"
script test/lib/fake-b.sh "function $S { echo \"\$1\" >> \"\$HOME/slept\"; }" "$S 0"
script test/lib/fake-c.sh "$S () {" '  echo "$1" >> "$HOME/slept"' '}'
# Real sleeps outside test/.
script tools/wait.sh "$S 3"
script skills/x/tools/wait.sh "  $S 3"
script waits.sh "true && $S 3"

# Real sleeps under test/. The check fails, and names the file, the line and the fix for each one, and gives no other
# finding: none for the allowed forms, and none outside test/.
bad=("$S 3" "$S 1" "$S 05" "$S 1.5" "$S 2m" "$S infinity" "$S '3'" "/bin/$S 3" "true && $S 3"
  "for _ in 1 2; do $S 3; done")
i=0
for l in "${bad[@]}"; do script "test/acceptance/w$i-lib.sh" ': start' "$l"; i=$((i + 1)); done
run_check
[ "$STATUS" = 1 ] || fail "expected the check to exit 1, got $STATUS"
expect_output "CHECK FAILED"
i=0
for l in "${bad[@]}"; do
  line="$(grep -F "test/acceptance/w$i-lib.sh:3: " "$OUT")" || fail "no finding for line 3 of a file with: $l"
  [ "$(printf '%s\n' "$line" | wc -l | tr -d ' ')" = 1 ] || fail "more than one finding for: $l"
  case "$line" in *"use "*poll*) ;; *) fail "the finding for '$l' doesn't name the fix, a short poll: $line" ;; esac
  case "$line" in *fake*) ;; *) fail "the finding for '$l' doesn't name the fix, a fake $S: $line" ;; esac
  i=$((i + 1))
done
n="$(grep -c 'is banned' "$OUT")"
[ "$n" = "${#bad[@]}" ] || fail "expected ${#bad[@]} findings, one for each real $S under test/, got $n"
exit 0
