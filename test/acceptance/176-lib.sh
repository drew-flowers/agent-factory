# shellcheck shell=bash
# For the #176 tests: a trunk, main, that holds docs/specs/area.md and notes/old.md besides fx_repo's README.md,
# and PR 9 for issue 5 that adds, changes or moves one file. Source test/lib/factory.sh first.

# md_repo [AUTO_MERGE] [DOCS_DIR]: fx_repo main <AUTO_MERGE>, then the files above on main, and milestone-2 from
# main. With a DOCS_DIR, main's .factory/config sets it.
md_repo() {
  fx_repo main "${1:-off}"
  [ $# -lt 2 ] || fx_set main DOCS_DIR "$2"
  fx_on main
  mkdir -p "$WORK/docs/specs" "$WORK/notes"
  echo "# A spec" > "$WORK/docs/specs/area.md"
  echo "# Old notes" > "$WORK/notes/old.md"
  fx_commit main "Add Markdown files"
  fx_branch milestone-2
}

# md_pr <base> add|change <path>, or md_pr <base> move <path> <new path> [changed]: PR 9 for issue 5 into <base>,
# a passing risk:low PR that does one thing to the file besides fx_pr's change. "changed" also adds a line to the
# moved file. Into milestone-2, issue 5 is in milestone 2.
md_pr() {
  local base="$1" op="$2" path="$3"
  fx_pr 5 9 "$base"
  g switch -q "$BRANCH"
  case "$op" in
    add | change) mkdir -p "$(dirname "$WORK/$path")"; echo "new text" >> "$WORK/$path" ;;
    move) mkdir -p "$(dirname "$WORK/$4")"; g mv "$path" "$4"
          [ "${5:-}" != changed ] || echo "new text" >> "$WORK/$4" ;;
  esac
  fx_commit_here "$op $path"
  fx_pr_open 5 9 "$base"
  [ "$base" = main ] || fx_state '.issues["5"].milestone = {number: 2, title: "Two"}'
}

# md_reasons <file>: the reasons in <file>, lines "- ...", that say "Markdown", in any case.
md_reasons() { grep -E '^- ' "$1" | grep -i 'markdown'; }

# expect_md_reason <file> <path>: <file> has exactly one reason that says "Markdown", and it names <path>.
expect_md_reason() {
  local hits
  hits="$(md_reasons "$1")"
  [ -n "$hits" ] || fail "no reason says Markdown"
  [ "$(printf '%s\n' "$hits" | wc -l | tr -d ' ')" = 1 ] || fail "more than one reason says Markdown: $hits"
  grep -qF -- "$2" <<<"$hits" || fail "the Markdown reason doesn't name $2: $hits"
}

# expect_no_md_reason: no line of the gate's output says "Markdown", in any case.
expect_no_md_reason() {
  ! grep -qi 'markdown' "$OUT" || fail "the gate gave a reason about Markdown"
}

# expect_milestone_merge: the gate merged PR 9 into milestone-2.
expect_milestone_merge() {
  expect_status 0
  expect_line "GATE: MERGED into milestone-2"
  state_is '.pulls["9"].merged == true'
}

# expect_md_flag <path>: the gate merged PR 9 into milestone-2 and flagged one reason that says Markdown and names
# <path>, in its output and in the factory-flags: comment, and issue 5 has factory:flagged. Leaves the flags in
# $FX/flags.
expect_md_flag() {
  expect_milestone_merge
  state_is '.issues["5"].labels | map(.name) | index("factory:flagged") != null'
  sed -n '/^flags for the milestone review:$/,/^GATE:/p' "$OUT" > "$FX/flags"
  expect_md_reason "$FX/flags" "$1"
  fx_comments 9 | grep '^"factory-flags:' | grep -i markdown | grep -qF -- "$1" \
    || fail "the factory-flags: comment doesn't say Markdown and name $1"
}
