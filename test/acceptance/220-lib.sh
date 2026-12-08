# shellcheck shell=bash
# For the #220 tests: issue bodies, merged PRs and the files they change, on the fake GitHub. Source
# test/lib/factory.sh and 183-lib.sh first.

# m_body <issue> <body>: set the issue's body.
m_body() { fx_state --arg n "$1" --arg b "$2" '.issues[$n].body = $b'; }

# m_merged <pr>: PR <pr> was merged: it's closed, with a merge time, as GitHub lists a merged PR.
m_merged() {
  fx_state --arg pr "$1" '.pulls[$pr] += {state: "closed", merged: true, merged_at: "2026-01-02T03:04:05Z"}'
}

# m_file <pr> <path> <additions> <deletions>: PR <pr> changes the file <path>, as GET pulls/<pr>/files lists it.
m_file() {
  fx_state --arg pr "$1" --arg f "$2" --argjson a "$3" --argjson d "$4" \
    '.pulls[$pr].files = ((.pulls[$pr].files // []) + [{filename: $f, status: "modified", additions: $a,
      deletions: $d, changes: ($a + $d)}])'
}

# expect_cell <row> <column regex> <value>
expect_cell() {
  local got
  got="$(cell "$1" "$2")"
  [ "$got" = "$3" ] || fail "row $1, column /$2/: expected $3, got '$got'"
}
