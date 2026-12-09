#!/usr/bin/env bash
# #221: Given a variant whose patch doesn't apply, then bench/run.sh names the variant and runs nothing.
# Here the patch applies to the base of issue 5 but not to that of issue 3, which comes second: nothing runs for
# either. Nothing runs either for a patch that git can't read.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Body five."
printf 'rule one\nrule end\n' > "$WORK/rules.txt"
fx_commit main "Remove rule two"
g switch -q -C main origin/main
b_built 3 41 null "Body three."
b_variant broken-one "rule: rule two
file: rules.txt
reason: no recorded reason
env: FACTORY_PARALLEL=3
$B_PATCH"

run_bench --repo o/bench --variant broken-one --runs 1 5 3
[ "$STATUS" != 0 ] || fail "bench/run.sh exited 0"
expect_output broken-one
expect_nothing_ran

b_variant garbled "rule: rule two
file: rules.txt
reason: no recorded reason
env:
diff --git a/rules.txt b/rules.txt
this isn't a patch
"
run_bench --repo o/bench --variant garbled --runs 1 5
[ "$STATUS" != 0 ] || fail "bench/run.sh exited 0 for a patch git can't read"
expect_output garbled
expect_nothing_ran
exit 0
