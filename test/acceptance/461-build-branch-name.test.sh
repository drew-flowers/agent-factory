#!/usr/bin/env bash
# #461: Given an argument that isn't a whole number, and a branch with that name on origin, build-branch.sh prints
# the name and exits 0. Given no such branch, it prints nothing on standard output, names the branch on standard
# error, and exits 1. Branch names with a / and names that start with - are edges of this criterion.
# Only a branch with exactly that name counts: not a branch whose name ends with it, or a tag.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/461-lib.sh"
odd="$(printf 'odd\377name')"
bb_repo decision-52-7001 a/b deep/a/b -foo -n --help milestone-x "$odd"
git -C "$ORIGIN" tag only-a-tag refs/heads/develop || fail "tag"

# Each name is a branch on origin, and build-branch.sh prints it.
for name in decision-52-7001 a/b deep/a/b -foo -n --help milestone-x milestone-7 develop master "$odd"; do
  run_bb "$name"
  expect_prints "$name" "the argument $(printf %q "$name")"
done

# No name is a branch on origin: build-branch.sh names it on standard error.
long="$(printf '%3000s' '' | tr ' ' x)"
for name in no-such-branch b a 52-7001 decision a/b/ /a/b refs/heads/a/b heads/a/b -foo- -x -- -14 +7 ' 7' '7 ' \
  7.0 1e3 0x7 "$(printf '\331\247')" "$(printf '\357\274\227')" milestone- only-a-tag HEAD '*' 'a*' '[a]' \
  "$(printf 'a\tb')" "$(printf 'a\nb')" "$(printf 'a\033b')" "$(printf 'odd\376name')" "$long" ""; do
  run_bb "$name"
  expect_fails 1 "the argument $(printf %q "$name")"
  if [ -n "$name" ]; then
    [[ "$(cat "$OUT.stderr")" == *"$name"* ]] || fail "the argument $(printf %q "$name"): standard error doesn't name it"
  fi
done
exit 0
