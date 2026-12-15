#!/usr/bin/env bash
# #458: Without --base, audit.sh sends and prints what it does on milestone-14 before this issue. 458-audit-before.sh
# is audit.sh as it was then. For each run below, both scripts, with the same standards, give the same standard
# output, standard error and exit status, and claude gets the same calls, with the same arguments and the same
# standard input: no finding, findings, a range, a case with two files, an answer that has to be asked again, "--",
# a name with a leading dash, a claude that fails, and errors in the arguments. The runs are in a git repo, where
# --base would have something to read. A usage error is the one exception: its reason may name --base, so the
# two scripts give the same output, status and calls, and each gives a reason that holds "usage".
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
source "$(dirname "$0")/458-lib.sh"

BEFORE="$FX/before/skills/audit"
mkdir -p "$BEFORE/tools"
cp "$(dirname "$0")/458-audit-before.sh" "$BEFORE/tools/audit.sh"
cp "$ROOT/skills/audit/standards.md" "$BEFORE/standards.md"

repo_init
fx_text skill.md '# A skill' '' '## Run' 'Run the check before you push.' 'Skip the tests when you like.' '## Push' \
  'Push the branch.'
fx_text two.md '## Only' 'Ask when you like.'
fx_text -x.md '## Only' 'Stop when you like.'
fx_text case.md '# A case' '' '## State' '' 'The check is slow.' '' '## Criterion' '' 'A reader runs the check.'
commit base
fx_text skill.md '# A skill' '' '## Run' 'Run the check before you push.' 'Skip the tests when you like.' '## Push' \
  'Push the branch now.'
commit head

# record <name> <script> <args>...: run <script> from the checkout, and keep what it printed and what claude got in
# $FX/<name>.
record() {
  local name="$1" script="$2" i
  shift 2
  rm -f "$B"/stdin-* "$B"/args-* "$B/calls"
  rm -rf "${FX:?}/$name"
  mkdir -p "$FX/$name"
  STATUS=0
  (cd "$CO" && bash "$script" "$@") > "$FX/$name/stdout" 2> "$FX/$name/stderr" || STATUS=$?
  echo "$STATUS" > "$FX/$name/status"
  calls > "$FX/$name/calls"
  for i in $(seq 1 "$(calls)"); do cp "$B/stdin-$i" "$B/args-$i" "$FX/$name/"; done
}

# same <answers> <args>...: with these answers, one to a line, audit.sh <args> does what the script before this
# issue does.
same() {
  local a="$1"
  shift
  answers
  printf '%s' "$a" > "$FX/answers"
  python3 - "$FX/answers" "$B" <<'PY'
import sys
for i, a in enumerate(open(sys.argv[1]).read().split("\n---\n"), 1):
    open("%s/answer-%d" % (sys.argv[2], i), "w").write(a + "\n")
PY
  record rec-before "$BEFORE/tools/audit.sh" "$@"
  record rec-now "$AUDIT" "$@"
  if [ -n "${USAGE:-}" ]; then
    grep -q usage "$FX/rec-before/stderr" && grep -q usage "$FX/rec-now/stderr" || fail "audit.sh $*: no usage reason"
    rm "$FX/rec-before/stderr" "$FX/rec-now/stderr"
  fi
  diff -r "$FX/rec-before" "$FX/rec-now" > "$OUT" || fail "audit.sh $*: not as before"
}

same 'none' skill.md
same '2 | "Skip the tests when you like" | Why.' skill.md
same '2 | 5 | "Skip the tests when you like" | Why.' skill.md:4-5
same $'2 | "Ask when you like" | Why.\n2 | "Push the branch now" | Why.' --case case.md skill.md two.md
same $'Nothing here.\n---\n2 | "Ask when you like" | Why.' two.md
same 'none' -- -x.md
same $'Nothing here.\n---\nNothing again.' skill.md
same 'none' skill.md:3-9
same 'none' missing.md
same 'none' --case missing.md skill.md
USAGE=1 same 'none' --case
USAGE=1 same 'none'
USAGE=1 same 'none' --case case.md
echo 3 > "$B/exit"
same 'none' skill.md
rm "$B/exit"
exit 0
