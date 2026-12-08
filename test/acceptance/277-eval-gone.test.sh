#!/usr/bin/env bash
# #277: eval.sh and its tests in test/verify-pr/ are gone. The EVALS_DIR comment in the config template says that
# the folder holds lazy-reading cases.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/277-lib.sh"
[ ! -e "$ROOT/skills/verify-pr/tools/eval.sh" ] || fail "skills/verify-pr/tools/eval.sh is still there"
for t in "$ROOT"/test/verify-pr/*; do
  [ -e "$t" ] || continue
  if grep -q 'eval\.sh' "$t"; then fail "a test in test/verify-pr/ still runs eval.sh: $t"; fi
done
# The comment block directly above the EVALS_DIR line.
comment="$(awk '/^#? *EVALS_DIR=/ { print block; exit } /^#/ { block = block "\n" $0; next } { block = "" }' \
  "$ROOT/skills/shape/templates/config")"
[ -n "$comment" ] || fail "no comment above EVALS_DIR in skills/shape/templates/config"
printf '%s' "$comment" | tr '\n' ' ' | grep -qiE 'lazy[- ]reading cases?' \
  || fail "the EVALS_DIR comment doesn't say the folder holds lazy-reading cases: $comment"
exit 0
