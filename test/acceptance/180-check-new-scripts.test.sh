#!/usr/bin/env bash
# #180: .factory/check.sh checks every shell script in a git checkout, tracked or not: a new script that fails
# `bash -n`, or that shellcheck warns about, fails the check before it's committed, and so does one in a folder git
# ignores.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/180-lib.sh"
# case_ <name> <file> <script> <fail line>
case_() {
  ( source "$(dirname "$0")/../lib/factory.sh"
    source "$(dirname "$0")/180-lib.sh"
    fx180_checkout
    git -C "$CO" init -q && git -C "$CO" add -A && git -C "$CO" commit -q -m start || fail "can't commit the checkout"
    printf 'ignored/\n' > "$CO/.gitignore"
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
exit 0
