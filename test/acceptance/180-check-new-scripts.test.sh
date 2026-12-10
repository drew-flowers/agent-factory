#!/usr/bin/env bash
# #180: .factory/check.sh checks every shell script in a git checkout, tracked or not: a new script that fails
# `bash -n`, or that shellcheck warns about, fails the check before it's committed, and so does one in a folder git
# ignores.
# A script that sources a file whose path shellcheck can't follow (SC1090), such as a path in a variable, doesn't
# fail the check's shellcheck step.
# The checkout's ste-lint is a stub whose selftest passes at once: these cases test the syntax and shellcheck steps.
# Each case starts from one of two saved checkouts: "plain", and "git", the same files committed to a git repo
# that ignores the folder ignored/.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
fx180_checkout
printf '%s\n' 'import sys' 'sys.exit(0)' > "$CO/skills/ste/tools/ste-lint.py"
fx_save plain
git -C "$CO" init -q && git -C "$CO" add -A && git -C "$CO" commit -q -m start || fail "can't commit the checkout"
printf 'ignored/\n' > "$CO/.gitignore"
fx_save git

# case_ <name> <file> <script> <fail line>: a new script <file> in the git checkout fails the check, and the results
# have <fail line>.
case_() {
  ( fx_restore git
    mkdir -p "$(dirname "$CO/$2")"
    printf '%s\n' "$3" > "$CO/$2"
    run_check180
    expect_status 1
    grep -qxF "$4" "$RESULTS" || fail "the results have no line \"$4\":
$(cat "$RESULTS")"
  ) || { echo "case: $1" >&2; exit 1; }
}
case_ "untracked, fails bash -n" new.sh $'#!/usr/bin/env bash\nif then fi (' "fail syntax"
case_ "untracked, shellcheck warns" lib/new.sh $'#!/usr/bin/env bash\nunused=1' "fail shellcheck"
case_ "ignored, fails bash -n" ignored/new.sh $'#!/usr/bin/env bash\nif then fi (' "fail syntax"

( fx_restore plain
  printf '%s\n' '#!/usr/bin/env bash' 'config="${1:?}"' '. "$config"' > "$CO/sources.sh"
  command -v shellcheck >/dev/null || fail "shellcheck isn't installed"
  shellcheck -S warning "$CO/sources.sh" > /dev/null 2>&1 \
    && fail "setup: shellcheck has no warning for the script, so the case proves nothing"
  run_check180
  expect_status 0
  ! grep -qxF "fail shellcheck" "$RESULTS" || fail "the shellcheck step failed:
$(cat "$OUT")"
) || { echo "case: a source that shellcheck can't follow" >&2; exit 1; }
exit 0
