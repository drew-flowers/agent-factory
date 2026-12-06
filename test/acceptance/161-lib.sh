# shellcheck shell=bash
# For the #161 tests. Source it after test/lib/factory.sh.
# "Step 4's commands" are the shell commands in verify-pr's step 4, the step that tests each criterion and, for a
# type:bug issue, runs the locked tests against the base. Step 4 runs from the line that starts "4. " to the line
# before the one that starts "5. ". Its commands are each line of a fenced block in that range, and each inline
# code span there that runs git, in the order of the text. The issue is 5, its PR is 9, the PR's base is main, and
# ACCEPTANCE_DIR is test/acceptance. A path under /tmp/ goes under the test's own folder instead.
# The commands run one by one in the clone, checked out at the PR's head as step 2 leaves it. <latest lock> is the
# latest amendment that the commands before it name in their output, acceptance/5.<k> with the highest <k>, or
# acceptance/5 if they name none.
# The check that the commands run is the base's, which copies the acceptance tests it finds in the checkout it
# checks to $FX/seen. So $FX/seen holds the tests that step 4 checked out into the base.

VERIFY_PR="$ROOT/skills/verify-pr/SKILL.md"

# step_range <n>: print the first line of step <n> and the first line of step <n>+1, separated by a space.
step_range() {
  local from to
  from="$(grep -nE "^$1\. " "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  to="$(grep -nE "^$(($1 + 1))\. " "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  { [ -n "$from" ] && [ -n "$to" ]; } || fail "setup: verify-pr has no step $1 followed by a step $(($1 + 1))"
  echo "$from $to"
}

# steps_code <first step> <last step>: print the commands of those steps, one a line, in the order of the text.
steps_code() {
  local from to
  read -r from _ <<<"$(step_range "$1")"
  read -r _ to <<<"$(step_range "$2")"
  md_code "$VERIFY_PR" | while IFS=$'\t' read -r n code; do
    { [ "$n" -ge "$from" ] && [ "$n" -lt "$to" ]; } || continue
    if [ "$(sed -n "${n}p" "$VERIFY_PR")" = "$code" ]; then
      printf '%s\n' "$code"
    elif [[ "$code" =~ ^[[:space:]]*git[[:space:]] ]]; then
      printf '%s\n' "$code"
    fi
  done
}

# step4_fill <latest lock>: read a command on stdin, and print it with the placeholders filled in. Fails on any
# other placeholder.
step4_fill() {
  local text
  text="$(sed -e 's#<N>#5#g' -e 's#<PR>#9#g' -e 's#<base>#main#g' -e "s#<latest lock>#$1#g" \
              -e 's#<ACCEPTANCE_DIR>#test/acceptance#g' -e "s#/tmp/#$FX/tmp/#g")"
  if grep -qE '<[A-Za-z_ -]+>' <<<"$text"; then fail "setup: step 4 has a placeholder this test can't fill: $text"; fi
  printf '%s\n' "$text"
}

# run_step4: run step 4's commands in the clone at the PR's head. All their output goes to $OUT.
run_step4() {
  local code line latest
  code="$(steps_code 4 4)"
  [ -n "$code" ] || fail "setup: step 4 has no commands"
  grep -qF 'checkout' <<<"$code" || fail "setup: step 4 has no command that checks out the tests"
  mkdir -p "$FX/tmp"
  : > "$OUT"
  g switch -q --detach "$HEAD_SHA"
  while IFS= read -r line; do
    latest="$(grep -oE 'acceptance/5\.[0-9]+' "$OUT" | sed 's#^acceptance/5\.##' | sort -n | tail -n 1)"
    latest="acceptance/5${latest:+.$latest}"
    (cd "$WORK" && bash -c "$(step4_fill "$latest" <<<"$line")") >> "$OUT" 2>&1 || true
  done <<<"$code"
}

# expect_seen <text> <other text>: step 4 checked out into the base a test that holds <text> and not <other text>.
expect_seen() {
  [ -f "$FX/seen/5.test.sh" ] || fail "step 4 checked out no acceptance test into the base"
  grep -qF -- "$1" "$FX/seen/5.test.sh" || fail "the base's test isn't the one with '$1': $(cat "$FX/seen/5.test.sh")"
  if grep -qF -- "$2" "$FX/seen/5.test.sh"; then fail "the base's test is the one with '$2'"; fi
}

# lock_on_origin <tag>: make <tag> on origin at the clone's HEAD, as the lock workflow does, and not in the clone.
lock_on_origin() {
  git -C "$WORK" push -q origin "HEAD:refs/tags/$1" 2>/dev/null || fail "setup: push $1"
}

# clone_tag plain|annotated <tag>: make <tag> in the clone only, at the clone's HEAD.
clone_tag() {
  if [ "$1" = plain ]; then g tag -f "$2"; else g tag -f -a "$2" -m "$2"; fi
}

# locked_repo: a repo whose base check copies the tests it checks to $FX/seen, with issue 5's branch in the clone.
# Its tests, which say "the lock on origin", are locked on origin as acceptance/5. The clone has no lock tag of
# its own.
locked_repo() {
  export FX_SEEN="$FX/seen"
  fx_repo main on
  fx_check_script main '[ -z "${FX_SEEN:-}" ] || { rm -rf "$FX_SEEN"; cp -R "$1/test/acceptance" "$FX_SEEN" 2>/dev/null; }
exit 0'
  fx_issue_branch 5
  fx_write_test 5 'exit 1 # the lock on origin'
  fx_commit_here "Add acceptance tests for #5"
  lock_on_origin acceptance/5
  # The lock commit, for the tests that branch from it.
  # shellcheck disable=SC2034
  LOCK_SHA="$(git -C "$WORK" rev-parse HEAD)"
}

# implement: add the PR's code to the branch, and open PR 9 for it.
implement() {
  g switch -q "$BRANCH"
  echo "the fix" > "$WORK/fix.txt"
  fx_commit_here "Fix #5"
  fx_pr_open 5 9
}
