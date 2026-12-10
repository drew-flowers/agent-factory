# shellcheck shell=bash
# For the #326 tests of FACTORY_CHECK_TESTS: this repo's .factory/check.sh, run on a small checkout whose tests
# and steps that aren't tests record that they ran. Source test/lib/factory.sh first.
# - Each test records its path, from the checkout's root, in $REC/ran when it runs.
# - A fake shellcheck, first on PATH, a fake skills/ste/tools/ste-lint.py and a rule, .factory/rules/rec, each
#   record their name in $REC/steps: "shellcheck", "ste" and "rule". Each one fails when a file of its name is in
#   $REC/fail.
# - The syntax step fails when the checkout holds bin/broken.sh, which bash -n rejects.
export CHECK="$ROOT/.factory/check.sh"
REC="$FX/rec"
mkdir -p "$REC/fail" "$FX/fakebin"
printf '#!/usr/bin/env bash\necho shellcheck >> %q\n[ ! -e %q ]\n' "$REC/steps" "$REC/fail/shellcheck" \
  > "$FX/fakebin/shellcheck"
chmod +x "$FX/fakebin/shellcheck"
export PATH="$FX/fakebin:$PATH"

# fx_steps <dir>: give the checkout at <dir> the fake ste selftest and the rule.
fx_steps() {
  mkdir -p "$1/skills/ste/tools" "$1/.factory/rules"
  printf 'import os, sys\nopen(%s, "a").write("ste\\n")\nsys.exit(1 if os.path.exists(%s) else 0)\n' \
    "'$REC/steps'" "'$REC/fail/ste'" > "$1/skills/ste/tools/ste-lint.py"
  printf '#!/usr/bin/env bash\necho rule >> %q\n[ ! -e %q ]\n' "$REC/steps" "$REC/fail/rule" > "$1/.factory/rules/rec"
  chmod +x "$1/.factory/rules/rec"
}

# fx_rec_test <dir> <path under dir> [exit status]: write a test that records <path> in $REC/ran, then exits
# with the status, 0 by default.
fx_rec_test() {
  mkdir -p "$(dirname "$1/$2")"
  printf '#!/usr/bin/env bash\necho %q >> %q\nexit %s\n' "$2" "$REC/ran" "${3:-0}" > "$1/$2"
}

# ran: the tests that ran since the records were cleared, one a line, sorted.
ran() { [ ! -f "$REC/ran" ] || LC_ALL=C sort "$REC/ran"; }

# clear_records: forget which tests and steps ran.
clear_records() { : > "$REC/ran"; : > "$REC/steps"; }
