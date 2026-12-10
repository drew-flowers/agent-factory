# shellcheck shell=bash
# For the tests of the gate's rules about verdicts, locked test results and CI. Source it after test/lib/factory.sh.
# A test builds each fixture once, saves it with keep, and restores it with use before each case (ADR 0042).

# keep <name> [variable...]: save the fixture as <name> with fx_save, and the values of the variables with it.
# Without variables, it saves HEAD_SHA and BRANCH.
keep() {
  local name="$1" v
  shift
  [ $# -gt 0 ] || set -- HEAD_SHA BRANCH
  : > "$FX/kept-vars"
  for v in "$@"; do printf '%s=%q\n' "$v" "${!v-}" >> "$FX/kept-vars"; done
  fx_save "$name"
}

# use <name>: put back the fixture that keep <name> saved, and the variables saved with it.
use() {
  fx_restore "$1"
  # shellcheck disable=SC1091
  . "$FX/kept-vars"
}

# fresh: remove every file of the fixture, so that the test can build another one in $FX.
fresh() { (cd "$FX" && find . -mindepth 1 -maxdepth 1 ! -name '.snap-*' -exec rm -rf {} +) || fail "fresh"; }
