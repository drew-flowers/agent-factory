# shellcheck shell=bash
# For the #470 tests. Source it after test/lib/factory.sh and test/acceptance/123-lib.sh.
# "An earlier test" is a file that is in ACCEPTANCE_DIR, test/acceptance, at the base, main. "A kept-test change"
# is a first lock's change to an earlier test: it modifies, deletes, renames, or changes the mode or the type of it.
# The issue is 5, its branch is issue-5-change, and issue 5 has no milestone.

# KEPT_CASES: the cases of a kept-test change, each a change that kept_change makes.
# shellcheck disable=SC2034
KEPT_CASES="modifies deletes renames mode symlink spaced dashed nested several"

# earlier_tests: main holds earlier tests of other issues: 1.test.sh, 3.test.sh, "a b.test.sh", "-x.test.sh" and
# deep/2.test.sh in test/acceptance. The clone is on issue-5-change, started from main.
earlier_tests() {
  local f
  fx_on main
  mkdir -p "$WORK/test/acceptance/deep"
  for f in 1 3 "a b" -x deep/2; do
    printf '#!/usr/bin/env bash\nexit 0 # %s\n' "$f" > "$WORK/test/acceptance/$f.test.sh"
  done
  fx_commit main "Add acceptance tests for #1 to #4"
  fx_issue_branch 5
}

# kept_change <case>: in the clone, change earlier tests as the case says, and leave the change uncommitted. Sets
# KEPT to the earlier tests that the change touches, one a line, as paths from the repo's root. The cases:
# modifies     changes the text of 1.test.sh, and adds issue 5's test.
# deletes      deletes 1.test.sh, and adds issue 5's test.
# renames      moves 1.test.sh to 6.test.sh in the same folder, and adds no other file.
# mode         makes 1.test.sh executable, and adds no file: a change to the mode alone.
# symlink      makes 3.test.sh a symbolic link to 1.test.sh, and adds issue 5's test.
# spaced       changes the text of "a b.test.sh", and adds issue 5's test.
# dashed       changes the text of "-x.test.sh", and adds no file.
# nested       changes the text of deep/2.test.sh, and adds issue 5's test.
# several      deletes 1.test.sh, makes deep/2.test.sh executable, and adds issue 5's test.
kept_change() {
  local d="$WORK/test/acceptance"
  case "$1" in
    modifies) echo 'exit 1' >> "$d/1.test.sh"; fx_write_test 5 'exit 0'; KEPT=test/acceptance/1.test.sh ;;
    deletes) rm "$d/1.test.sh"; fx_write_test 5 'exit 0'; KEPT=test/acceptance/1.test.sh ;;
    renames) mv "$d/1.test.sh" "$d/6.test.sh"; KEPT=test/acceptance/1.test.sh ;;
    mode) chmod +x "$d/1.test.sh"; KEPT=test/acceptance/1.test.sh ;;
    symlink) rm "$d/3.test.sh"; ln -s 1.test.sh "$d/3.test.sh"; fx_write_test 5 'exit 0'
      KEPT=test/acceptance/3.test.sh ;;
    spaced) echo 'exit 1' >> "$d/a b.test.sh"; fx_write_test 5 'exit 0'; KEPT="test/acceptance/a b.test.sh" ;;
    dashed) echo 'exit 1' >> "$d/-x.test.sh"; KEPT=test/acceptance/-x.test.sh ;;
    nested) echo 'exit 1' >> "$d/deep/2.test.sh"; fx_write_test 5 'exit 0'; KEPT=test/acceptance/deep/2.test.sh ;;
    several)
      rm "$d/1.test.sh"; chmod +x "$d/deep/2.test.sh"; fx_write_test 5 'exit 0'
      KEPT="test/acceptance/1.test.sh
test/acceptance/deep/2.test.sh" ;;
    *) fail "setup: no case $1" ;;
  esac
  [ -n "$(git -C "$WORK" status --porcelain -- test/acceptance)" ] || fail "setup: the case $1 changes nothing"
}

# kept_commit <case>: make the case's change, and commit it on the branch as a first lock's commit, "Add
# acceptance tests for #5", the only commit after main. Sets SHA, and KEPT as kept_change does.
kept_commit() {
  kept_change "$1"
  fx_commit_here "Add acceptance tests for #5"
  SHA="$(git -C "$WORK" rev-parse HEAD)"
  [ "$(git -C "$WORK" rev-list --count HEAD --not origin/main)" = 1 ] || fail "setup: more than one commit after main"
  [ -z "$(git -C "$WORK" diff --name-only "$SHA^" "$SHA" -- . ':(exclude)test/acceptance')" ] \
    || fail "setup: the commit changes a file outside test/acceptance"
}

# expect_names <text> <what>: <text> names each file in KEPT. <what> says whose text it is.
expect_names() {
  local f
  while IFS= read -r f; do
    grep -qF -- "$f" <<<"$1" || fail "$2 doesn't name $f: $1"
  done <<<"$KEPT"
}
