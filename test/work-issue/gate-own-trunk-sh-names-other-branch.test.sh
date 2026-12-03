#!/usr/bin/env bash
# The verifier's probe A on PR 48: main holds the gate's scripts, and milestone-1 was cut before them. A gate
# copy whose merge-gate.sh is main's, but whose trunk.sh prints milestone-1, must still refuse: the default
# branch's trunk.sh names the trunk, not the copy's. It names trunk.sh and makes no write to GitHub.
source "$(dirname "$0")/../lib/factory.sh"
fx_repo main on
fx_branch milestone-1 main
fx_trunk_holds_gate
fx_pr 5 9 milestone-1
fx_state '.issues["5"].milestone = {number: 1, title: "One"}'
GATE="$(fx_gate_copy changed)"
printf '#!/usr/bin/env bash\necho milestone-1\n' > "$(dirname "$GATE")/trunk.sh"
: > "$FAKE_GH_LOG"
fx_gate 9
expect_status 1
expect_line "GATE: NOT READY"
grep -F "trunk.sh" "$OUT" | grep -qw main || fail "no line names main and trunk.sh"
expect_no_writes
state_is '.pulls["9"].merged == false'
