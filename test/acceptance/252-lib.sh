# shellcheck shell=bash
# For the #252 tests: principle citations and decisions on the fake GitHub, principle skills in the project, and the
# principle counts in counts.sh's "## Counts" section. Source test/lib/factory.sh, 183-lib.sh and 220-lib.sh first.
# The plugin's principle skills used here, fix-root-causes and model-the-domain, ship in skills/ (ADR 0035).

# project_skill <name> <frontmatter line for the description> [body]: a skill of the project, in the clone's
# .claude/skills/<name>/SKILL.md, committed and pushed.
project_skill() {
  mkdir -p "$WORK/.claude/skills/$1"
  printf -- '---\nname: %s\n%s\n---\n\n# %s\n\n%s\n' "$1" "$2" "$1" "${3:-}" > "$WORK/.claude/skills/$1/SKILL.md"
  g add -A
  g commit -q -m "Add the skill $1"
  g push -q origin HEAD
}

# pr_body <pr> <body>: set the body of PR <pr>.
pr_body() { fx_state --arg pr "$1" --arg b "$2" '.pulls[$pr].body = $b'; }

# escalate <issue> <comment id> <decision>: the issue has an escalation comment, then a comment with <decision>.
escalate() {
  m_comment "$1" "$2" "factory-escalation: The criteria leave the design of the cache open.
factory-considered: none settles it."
  m_comment "$1" "$(($2 + 1))" "$3"
}

# citations <name>: the citations of principle <name>, from the table in "## Counts" whose first heading names
# principles. <name> may be "total". Prints nothing when the table has no row for it. Ignores case, and backticks
# and asterisks around a cell.
citations() {
  awk -v row="$1" '
    function trim(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
    { sub(/\r$/, "") }
    /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    !ins { next }
    !/^\|/ { tab = 0; hdr = 0; next }
    { n = split($0, f, "|") }
    !hdr { hdr = 1; tab = (n > 2 && tolower(trim(f[2])) ~ /principle/); next }
    !tab || trim(f[2]) ~ /^:?-+:?$/ { next }
    tolower(trim(f[2])) == tolower(row) { print trim(f[3]); exit }
  ' "$OUT"
}

# expect_citations <name> <number>
expect_citations() {
  local got
  got="$(citations "$1")"
  [ "$got" = "$2" ] || fail "principle $1: expected $2 citations, got '$got'"
}

# expect_no_citations <name>: the table has no row for <name>, or a row with 0.
expect_no_citations() {
  local got
  got="$(citations "$1")"
  [ -z "$got" ] || [ "$got" = 0 ] || fail "principle $1: expected no citations, got '$got'"
}

# expect_settled <number>: the section has the line "escalations that a principle would have settled: <number>",
# in any case.
expect_settled() {
  local got
  got="$(awk '{ sub(/\r$/, "") } /^## / { ins = ($0 ~ /^## Counts[ \t]*$/); next }
    ins && tolower($0) ~ /^escalations that a principle would have settled: / { sub(/^[^:]*: /, ""); print }' "$OUT")"
  [ "$got" = "$1" ] || fail "escalations that a principle would have settled: expected $1, got '$got'"
}
