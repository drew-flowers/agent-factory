#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. Exit 0 only if it's good.
#
# The gate runs it with FACTORY_RESULTS set to a file path. Write one line per test file there, so the gate can
# see that every locked acceptance test ran and passed:
#   pass <path>    every test in the file ran and passed
#   fail <path>    anything else
# <path> is relative to the checkout root, such as test/acceptance/5.test.sh. For example, in a loop over tests:
#   if run_test "$t"; then r=pass; else r=fail; fi
#   [ -z "${FACTORY_RESULTS:-}" ] || printf '%s %s\n' "$r" "$t" >> "$FACTORY_RESULTS"
# A step that isn't a test, such as a linter, writes "fail <step>" when it fails, such as "fail lint". Before it
# locks new acceptance tests, lock-tests.sh refuses while the results hold a fail line for anything else.
# The gate ignores these lines.
echo "No check configured: edit .factory/check.sh" >&2
exit 1
