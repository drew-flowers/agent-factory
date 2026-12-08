# shellcheck shell=bash
# For the #217 tests. Source it after test/lib/factory.sh.
# land.sh runs beside a fake ci-wait.sh and, on main, a fake gate. A fake plays its k-th call from the files
# $FX217/<ci|gate>.<k>.out (what it prints) and $FX217/<ci|gate>.<k>.rc (its exit status, 0 if missing), and
# appends "<ci|gate> <k> <arguments>" to $FX217/calls. A call with no file prints nothing and exits 0.
# The PR is 9. "The result" is the last line of land.sh's output, "LAND: <result>".

# shellcheck disable=SC2034 # The tests that source this read LAND_TOOLS.
LAND_TOOLS="$ROOT/skills/work-issue/tools"
# The results and their codes, as land.sh's first comment lines list them.
LAND_RESULTS=("MERGED" "REFUSED" "CI FAILED" "CI STILL RUNNING" "NEEDS OWNER" "BEHIND" "NEEDS VERDICT")

# land_repo: a repo whose main holds a fake gate at the path of the real one, and the real trunk.sh, and a folder
# $FX/land with a copy of land.sh, the real trunk.sh, a fake ci-wait.sh, and a gate that must not run: the one
# beside land.sh. Sets LAND to the copy of land.sh.
land_repo() {
  fx_repo main off
  FX217="$FX/217"; export FX217
  mkdir -p "$FX217" "$FX/land"
  : > "$FX217/calls"
  fake_tool gate > "$FX/gate.fake"
  fx_on main
  mkdir -p "$WORK/skills/work-issue/tools"
  cp "$FX/gate.fake" "$WORK/skills/work-issue/tools/merge-gate.sh"
  cp "$LAND_TOOLS/trunk.sh" "$WORK/skills/work-issue/tools/trunk.sh"
  fx_commit main "Add the gate"
  LAND="$FX/land/land.sh"
  [ -f "$LAND_TOOLS/land.sh" ] || fail "no skills/work-issue/tools/land.sh"
  cp "$LAND_TOOLS/land.sh" "$LAND"
  cp "$LAND_TOOLS/trunk.sh" "$FX/land/trunk.sh"
  fake_tool ci > "$FX/land/ci-wait.sh"
  printf '#!/usr/bin/env bash\necho "gate %s" >> "%s"\necho "BESIDE LAND.SH"\nexit 0\n' '$*' "$FX217/calls" \
    > "$FX/land/merge-gate.sh"
  chmod +x "$FX/land/"*.sh
}

# fake_tool <ci|gate>: print the script of the fake.
fake_tool() {
  cat <<EOF
#!/usr/bin/env bash
which=$1
f="\${FX217:?}"
k=\$(( \$(grep -c "^\$which " "\$f/calls") + 1 ))
echo "\$which \$k \$*" >> "\$f/calls"
[ ! -f "\$f/\$which.\$k.out" ] || cat "\$f/\$which.\$k.out"
rc=0; [ ! -f "\$f/\$which.\$k.rc" ] || rc="\$(cat "\$f/\$which.\$k.rc")"
exit "\$rc"
EOF
}

# play <ci|gate> <k> <status> [line...]: the k-th call of the fake prints the lines and exits with <status>.
play() {
  local which="$1" k="$2" rc="$3"
  shift 3
  if [ $# -gt 0 ]; then printf '%s\n' "$@" > "$FX217/$which.$k.out"; else : > "$FX217/$which.$k.out"; fi
  echo "$rc" > "$FX217/$which.$k.rc"
}

# land [args...]: run land.sh in the clone, with the PR 9 unless args are given. Sets STATUS; the output is in $OUT.
land() {
  STATUS=0
  [ $# -gt 0 ] || set -- 9
  (cd "$WORK" && bash "$LAND" "$@") > "$OUT" 2>&1 || STATUS=$?
}

# calls: the fakes' calls so far, one per line, such as "ci 1 9".
calls() { cut -d' ' -f1,3- "$FX217/calls" | tr '\n' ';'; }

# expect_result <result>: the last line of the output is "LAND: <result>", and no other line starts with "LAND:".
expect_result() {
  [ "$(tail -n 1 "$OUT")" = "LAND: $1" ] || fail "the last line isn't 'LAND: $1'"
  [ "$(grep -c '^LAND:' "$OUT")" = 1 ] || fail "more than one LAND: line"
}

# expect_calls <expected>: calls says <expected>, such as "ci 9;gate 9;".
expect_calls() { [ "$(calls)" = "$1" ] || fail "expected the calls '$1', got '$(calls)'"; }
