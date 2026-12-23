# shellcheck shell=bash
# shellcheck disable=SC2034 # STATUS, FACTORY and PROJECT are read by the tests and by expect_status.
# For the #644 tests: a fresh project, and runs of setup.sh --check and --replace in it.
# Source test/lib/factory.sh and 104-lib.sh first.

FACTORY=(.claude/hooks/lock-acceptance.sh .github/workflows/factory-lock.yml .github/workflows/factory-cleanup.yml
  .factory/source-files.sh .factory/rules/bans.sh .factory/rules/comments.sh .factory/rules/file-size.sh)
# The project files, without .factory/config.
PROJECT=(.factory/check.sh .factory/bans REVIEW.md .claude/settings.json docs/README.md docs/roadmap.md)

# fresh_project: a fresh project, saved as the fixture "fresh". A gh first on PATH records each call in
# $FX/gh-calls, for the runs that mustn't call GitHub.
fresh_project() {
  setup_new
  setup_run
  expect_status 0
  mkdir "$FX/nogh"
  printf '#!/bin/sh\necho "$*" >> "%s"\n' "$FX/gh-calls" > "$FX/nogh/gh"
  chmod +x "$FX/nogh/gh"
  fx_save fresh
}

# snapshot [folder]: every path of the project (or of <folder>) outside .git, with its mode and its contents' sum.
snapshot() {
  (cd "${1:-$WORK}" && find . -path ./.git -prune -o -print | LC_ALL=C sort | while IFS= read -r f; do
    sum=""; [ ! -f "$f" ] || sum="$(cksum < "$f")"
    # shellcheck disable=SC2012 # ls gives the mode on Linux and macOS alike.
    echo "$f $(ls -ld "$f" | cut -c1-10) $sum"
  done)
}

# setup_cli <argument>...: run setup.sh from $FX with these arguments. Sets STATUS; stdout is in $OUT.stdout,
# stderr in $OUT.stderr and both in $OUT.
setup_cli() {
  STATUS=0
  (cd "$FX" && PATH="$FX/nogh:$PATH" bash "$SETUP_SH" "$@") > "$OUT.stdout" 2> "$OUT.stderr" || STATUS=$?
  cat "$OUT.stdout" "$OUT.stderr" > "$OUT"
}

no_gh() { [ ! -e "$FX/gh-calls" ] || fail "setup.sh called gh: $(cat "$FX/gh-calls")"; }

# check_says [line]...: setup.sh --check prints exactly these lines, in any order. It exits 1, or 0 when there's
# no line. It changes no file and doesn't call gh.
check_says() {
  local before want=""
  before="$(snapshot)"
  setup_cli --check "$WORK"
  [ $# = 0 ] || want="$(printf '%s\n' "$@" | LC_ALL=C sort)"
  [ "$(LC_ALL=C sort "$OUT.stdout")" = "$want" ] || fail "--check: expected the lines '$want'"
  expect_status "$(($# > 0 ? 1 : 0))"
  [ "$(snapshot)" = "$before" ] || fail "--check changed the project"
  no_gh
}

# config_add <line>: add a line to the project's config.
config_add() { printf '%s\n' "$1" >> "$WORK/.factory/config"; }
