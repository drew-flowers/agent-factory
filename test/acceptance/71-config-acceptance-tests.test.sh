#!/usr/bin/env bash
# #71: Given skills/shape/templates/config, then it describes ACCEPTANCE_TESTS and leaves it unset. This repo's
# .factory/config sets ACCEPTANCE_TESTS='\.test\.sh$'.
# "Describes": a comment line names ACCEPTANCE_TESTS. "Leaves it unset": reading the template as the gate does sets
# no ACCEPTANCE_TESTS.
source "$(dirname "$0")/../lib/factory.sh"
t="$ROOT/skills/shape/templates/config"
grep -qE '^[[:space:]]*#.*ACCEPTANCE_TESTS' "$t" || fail "the template has no comment about ACCEPTANCE_TESTS"
[ -z "$(unset ACCEPTANCE_TESTS; eval "$(cat "$t")" >/dev/null 2>&1; printf '%s' "${ACCEPTANCE_TESTS+set}")" ] \
  || fail "the template sets ACCEPTANCE_TESTS"
grep -qxF "ACCEPTANCE_TESTS='\\.test\\.sh\$'" "$ROOT/.factory/config" \
  || fail "this repo's .factory/config doesn't set ACCEPTANCE_TESTS='\\.test\\.sh\$'"
exit 0
