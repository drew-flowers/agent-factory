# shellcheck shell=bash
# For the #137 tests. Source it after test/lib/factory.sh, 155-lib.sh and 123-lib.sh.
# "Step 3": item 3 of the Workflow section of skills/work-issue/SKILL.md, with its continuation lines. "Says": one
# of its sentences matches each of the given patterns, in lower case (has_sentence in 155-lib.sh).
# "A refusal that says to start the branch again": a factory-lock refused: reply that holds "start the branch
# again", in any case, as the lock workflow's two first-lock refusals do. The issue is 5, and its branch is
# issue-5-change.

# step3: print step 3. Fail if there is none.
step3() {
  local text
  text="$(section "$ROOT/skills/work-issue/SKILL.md" Workflow | step 3)"
  [ -n "$text" ] || fail "work-issue has no step 3 in its Workflow section"
  printf '%s\n' "$text"
}

# expect_force_push: some line of the output names both --force-with-lease and the issue branch, $BRANCH, as a
# push that replaces the branch on origin does.
expect_force_push() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in *--force-with-lease*"$BRANCH"* | *"$BRANCH"*--force-with-lease*) return 0 ;; esac
  done < <(tr -d '\r' < "$OUT")
  fail "no line of the output names both --force-with-lease and $BRANCH"
}
