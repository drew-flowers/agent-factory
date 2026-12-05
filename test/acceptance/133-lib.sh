# shellcheck shell=bash
# For the #133 tests. Source it after test/lib/factory.sh.
# "Step 5's commands" are the shell commands in verify-pr's step 5, the step that lists the amendments and reads
# their changes. Step 5 runs from the line that starts "5. " to the line before the one that starts "6. ". Its
# commands are each line of a fenced block in that range, and each inline code span there that runs git. The issue
# is 5 and its PR is 9, and ACCEPTANCE_DIR is test/acceptance. The commands without <k> list the amendments. Then,
# for each amendment acceptance/5.<k> that they list, the commands with <k> read its reason and its change.

VERIFY_PR="$ROOT/skills/verify-pr/SKILL.md"

# step5_code: print step 5's commands, one a line, in the order of the text.
step5_code() {
  local from to
  from="$(grep -nE '^5\. ' "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  to="$(grep -nE '^6\. ' "$VERIFY_PR" | head -n 1 | cut -d: -f1)"
  { [ -n "$from" ] && [ -n "$to" ]; } || fail "setup: verify-pr has no step 5 followed by a step 6"
  # A fenced line is the whole of its source line. A span is only part of its line, inside backticks.
  md_code "$VERIFY_PR" | while IFS=$'\t' read -r n code; do
    { [ "$n" -ge "$from" ] && [ "$n" -lt "$to" ]; } || continue
    if [ "$(sed -n "${n}p" "$VERIFY_PR")" = "$code" ]; then
      printf '%s\n' "$code"
    elif [[ "$code" =~ ^[[:space:]]*git[[:space:]] ]]; then
      printf '%s\n' "$code"
    fi
  done
}

# fill <k>: read commands on stdin, and print them with the placeholders filled in. Fails on any other placeholder.
fill() {
  local text
  text="$(sed -e 's#<N>#5#g' -e 's#<PR>#9#g' -e "s#<k>#$1#g" -e 's#<ACCEPTANCE_DIR>#test/acceptance#g')"
  if grep -qE '<[A-Za-z_-]+>' <<<"$text"; then fail "setup: step 5 has a placeholder this test can't fill: $text"; fi
  printf '%s\n' "$text"
}

# run_step5: run step 5's commands in the clone. The listing's output goes to $FX/list, and all the output, the
# reasons and changes included, to $OUT.
run_step5() {
  local code list read k
  code="$(step5_code)"
  [ -n "$code" ] || fail "setup: step 5 has no commands"
  list="$(grep -vF '<k>' <<<"$code" | fill 0)"
  read="$(grep -F '<k>' <<<"$code" || true)"
  (cd "$WORK" && bash -c "$list") > "$FX/list" 2>&1
  cp "$FX/list" "$OUT"
  [ -n "$read" ] || return 0
  for k in $(grep -oE 'acceptance/5\.[0-9]+' "$FX/list" | sed 's#^acceptance/5\.##' | sort -un); do
    (cd "$WORK" && bash -c "$(fill "$k" <<<"$read")") >> "$OUT" 2>&1
  done
}

# lock_on_origin <tag>: make <tag> on origin at the clone's HEAD, as the lock workflow does, and not in the clone.
lock_on_origin() {
  git -C "$WORK" push -q origin "HEAD:refs/tags/$1" 2>/dev/null || fail "setup: push $1"
}

# amended_repo: a repo with issue 5's branch in the clone, its tests locked on origin as acceptance/5. The clone
# has no lock tag of its own.
amended_repo() {
  fx_repo main on
  fx_issue_branch 5
  fx_write_test 5 'exit 0 # the first lock'
  fx_commit_here "Add acceptance tests for #5"
  lock_on_origin acceptance/5
}
